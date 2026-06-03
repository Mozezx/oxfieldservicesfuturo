import {
  BadRequestException,
  Injectable,
  InternalServerErrorException,
  Logger,
  ServiceUnavailableException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { createClient, SupabaseClient } from '@supabase/supabase-js';
import OpenAI from 'openai';
import { extname } from 'path';

const IMAGE_MIME = ['image/jpeg', 'image/png', 'image/webp', 'image/gif'];
const MAX_IMAGE = 20 * 1024 * 1024; // 20 MB

// OpenAI aceita estes contentores de áudio; o MediaRecorder do browser produz webm/opus.
const AUDIO_MIME = [
  'audio/webm',
  'audio/ogg',
  'audio/mpeg',
  'audio/mp3',
  'audio/wav',
  'audio/x-wav',
  'audio/mp4',
  'audio/m4a',
  'audio/x-m4a',
  'video/webm',
];
const MAX_AUDIO = 25 * 1024 * 1024; // limite da API de transcrição

const AGENT_UPLOADS_BUCKET = 'agent-uploads';

/**
 * Mídia do assistente do admin: imagens (vision) e áudio (voz→texto). Reusa o mesmo
 * Supabase Storage e a mesma chave OpenAI do resto do agente. Guarda URLs (nunca
 * base64) e devolve só o essencial ao cliente.
 */
@Injectable()
export class AgentMediaService {
  private readonly log = new Logger(AgentMediaService.name);
  private readonly supabase: SupabaseClient = createClient(
    process.env.SUPABASE_URL!,
    process.env.SUPABASE_SERVICE_KEY!,
  );
  private readonly openai: OpenAI;
  private readonly transcribeModel: string;
  /** Garante a criação do bucket uma só vez por processo. */
  private bucketReady?: Promise<void>;

  constructor(private readonly config: ConfigService) {
    this.openai = new OpenAI({
      apiKey: this.config.get<string>('OPENAI_API_KEY') ?? 'missing',
      baseURL: this.config.get<string>('OPENAI_BASE_URL') || undefined,
    });
    this.transcribeModel =
      this.config.get<string>('OPENAI_TRANSCRIBE_MODEL') ?? 'whisper-1';
  }

  private assertKey() {
    if (!this.config.get<string>('OPENAI_API_KEY')) {
      throw new ServiceUnavailableException(
        'Agente de IA não configurado (OPENAI_API_KEY).',
      );
    }
  }

  /** Cria o bucket público `agent-uploads` se ainda não existir (idempotente). */
  private async ensureBucket(): Promise<void> {
    if (!this.bucketReady) {
      this.bucketReady = (async () => {
        const { data } = await this.supabase.storage.getBucket(
          AGENT_UPLOADS_BUCKET,
        );
        if (data) return;
        const { error } = await this.supabase.storage.createBucket(
          AGENT_UPLOADS_BUCKET,
          { public: true, fileSizeLimit: MAX_IMAGE },
        );
        // Corrida entre processos: outro pode tê-lo criado entretanto.
        if (error && !/already exists/i.test(error.message)) {
          this.log.warn(`Falha ao criar bucket ${AGENT_UPLOADS_BUCKET}: ${error.message}`);
        }
      })().catch((e) => {
        // Não bloqueia o upload — o bucket pode já existir e o getBucket ter falhado.
        this.bucketReady = undefined;
        this.log.warn(`ensureBucket: ${e instanceof Error ? e.message : e}`);
      });
    }
    return this.bucketReady;
  }

  /**
   * Sobe uma imagem ao Storage e devolve a URL pública. O cliente coloca essa URL
   * numa parte `{type:'image_url'}` da mensagem — nunca base64.
   */
  async uploadImage(
    userKey: string,
    file: Express.Multer.File,
  ): Promise<{ url: string }> {
    if (!file) throw new BadRequestException('Imagem é obrigatória.');
    if (!IMAGE_MIME.includes(file.mimetype)) {
      throw new BadRequestException(
        'Tipo de imagem não permitido. Use jpeg, png, webp ou gif.',
      );
    }
    if (file.size > MAX_IMAGE) {
      throw new BadRequestException('Imagem excede o limite de 20 MB.');
    }

    await this.ensureBucket();

    const ext = extname(file.originalname) || '.png';
    const safeKey = (userKey || 'anon').replace(/[^a-zA-Z0-9_-]/g, '_');
    const storagePath = `${safeKey}/${Date.now()}-${Math.random()
      .toString(36)
      .slice(2, 8)}${ext}`;

    const { error } = await this.supabase.storage
      .from(AGENT_UPLOADS_BUCKET)
      .upload(storagePath, file.buffer, {
        contentType: file.mimetype,
        cacheControl: 'public, max-age=31536000, immutable',
      });
    if (error) {
      throw new InternalServerErrorException(
        `Falha no upload da imagem: ${error.message}`,
      );
    }

    const {
      data: { publicUrl },
    } = this.supabase.storage.from(AGENT_UPLOADS_BUCKET).getPublicUrl(storagePath);
    return { url: publicUrl };
  }

  /** Transcreve áudio (voz → texto) com a API de transcrição da OpenAI. */
  async transcribe(file: Express.Multer.File): Promise<{ text: string }> {
    this.assertKey();
    if (!file) throw new BadRequestException('Áudio é obrigatório.');
    // O MediaRecorder por vezes anexa codecs ao mimetype (ex.: audio/webm;codecs=opus).
    const baseMime = file.mimetype.split(';')[0].trim();
    if (!AUDIO_MIME.includes(baseMime)) {
      throw new BadRequestException(
        `Tipo de áudio não suportado (${baseMime}). Use webm, ogg, mp3, wav, mp4 ou m4a.`,
      );
    }
    if (file.size > MAX_AUDIO) {
      throw new BadRequestException('Áudio excede o limite de 25 MB.');
    }

    const upload = await OpenAI.toFile(
      file.buffer,
      file.originalname || 'audio.webm',
      { type: baseMime },
    );

    try {
      const res = await this.openai.audio.transcriptions.create({
        file: upload,
        model: this.transcribeModel,
      });
      return { text: (res.text ?? '').trim() };
    } catch (err) {
      const message = err instanceof Error ? err.message : 'erro desconhecido';
      this.log.warn(`transcribe falhou: ${message}`);
      throw new InternalServerErrorException(`Falha na transcrição: ${message}`);
    }
  }
}
