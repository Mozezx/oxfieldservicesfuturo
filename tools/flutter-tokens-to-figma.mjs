#!/usr/bin/env node
/**
 * flutter-tokens-to-figma.mjs
 *
 * Lê os arquivos .dart de tema do Flutter e exporta um JSON compatível com
 * Tokens Studio for Figma (W3C Design Tokens format).
 *
 * Uso:
 *   node tools/flutter-tokens-to-figma.mjs
 *
 * Importar no Figma:
 *   1. Instale o plugin "Tokens Studio for Figma" (gratuito)
 *   2. Tokens Studio > Settings > Load from file > selecione docs/design-tokens/tokens.json
 *   3. Apply tokens para aplicar nas camadas
 */

import { readFileSync, writeFileSync, mkdirSync, existsSync } from 'fs';
import { resolve, dirname, join } from 'path';
import { fileURLToPath } from 'url';

const __filename = fileURLToPath(import.meta.url);
const __dir     = dirname(__filename);
const ROOT      = resolve(__dir, '..');

const SRC = {
  colors:    join(ROOT, 'ox-app-client/lib/core/theme/app_colors.dart'),
  gradients: join(ROOT, 'ox-app-client/lib/core/theme/app_gradients.dart'),
  theme:     join(ROOT, 'ox-app-client/lib/core/theme/app_theme.dart'),
  button:    join(ROOT, 'ox-app-client/lib/core/widgets/ox_button.dart'),
};
const OUTPUT = join(ROOT, 'docs/design-tokens/tokens.json');

// ─── Helpers ─────────────────────────────────────────────────────────────────

/** Flutter Color(0xAARRGGBB) → '#RRGGBB' ou 'rgba(r,g,b,a)' */
function flutterColorToValue(raw) {
  const h = raw.replace(/^0x/i, '').padStart(8, 'f');
  const alpha = parseInt(h.slice(0, 2), 16) / 255;
  const hex   = `#${h.slice(2, 8).toUpperCase()}`;
  if (alpha >= 0.999) return hex;
  const r = parseInt(h.slice(2, 4), 16);
  const g = parseInt(h.slice(4, 6), 16);
  const b = parseInt(h.slice(6, 8), 16);
  return `rgba(${r}, ${g}, ${b}, ${+alpha.toFixed(3)})`;
}

// ─── Parsers ──────────────────────────────────────────────────────────────────

function parseColors(src) {
  const out = {};

  // static const name = Color(0xAARRGGBB)
  const colorRe = /static\s+const\s+(\w+)\s*=\s*Color\((0x[0-9A-Fa-f]{8})\)/g;
  let m;
  while ((m = colorRe.exec(src)) !== null) {
    out[m[1]] = { $value: flutterColorToValue(m[2]), $type: 'color' };
  }

  // static const alias = otherToken;
  const aliasRe = /static\s+const\s+(\w+)\s*=\s*(\w+);/g;
  while ((m = aliasRe.exec(src)) !== null) {
    const [, alias, ref] = m;
    if (out[ref]) {
      out[alias] = { $value: `{colors.${ref}}`, $type: 'color' };
    }
  }

  return out;
}

function parseGradients(src) {
  const out = {};
  const blockRe = /static\s+const\s+(\w+)\s*=\s*LinearGradient\(([\s\S]*?)\);/g;
  let bm;
  while ((bm = blockRe.exec(src)) !== null) {
    const [, name, body] = bm;

    const colors = [];
    const colorRe = /Color\((0x[0-9A-Fa-f]{8})\)/g;
    let cm;
    while ((cm = colorRe.exec(body)) !== null) {
      colors.push(flutterColorToValue(cm[1]));
    }

    const stopsMatch = /stops:\s*\[([\d.,\s]+)\]/.exec(body);
    const stops = stopsMatch
      ? stopsMatch[1].split(',').map(s => parseFloat(s.trim())).filter(n => !isNaN(n))
      : null;

    // Figma ainda não tem $type nativo para gradiente no spec W3C;
    // armazenamos como string descritiva — Tokens Studio aceita como "other"
    out[name] = {
      $value: colors.join(' → '),
      $type: 'other',
      $description: `LinearGradient colors: [${colors.join(', ')}]${stops ? `  stops: [${stops.join(', ')}]` : ''}`,
    };
  }
  return out;
}

function buildSpacing() {
  // Valores de SizedBox/padding extraídos manualmente das telas
  const values = [2, 4, 6, 8, 10, 12, 14, 16, 20, 24, 28, 32, 36, 40, 48];
  const out = {};
  for (const v of values) {
    out[`${v}`] = { $value: `${v}`, $type: 'spacing' };
  }
  return out;
}

function buildBorderRadius() {
  return {
    sm:     { $value: '8',   $type: 'borderRadius', $description: 'Pequenos chips/badges' },
    md:     { $value: '14',  $type: 'borderRadius', $description: 'Inputs, botões, social buttons' },
    lg:     { $value: '20',  $type: 'borderRadius', $description: 'Cards' },
    full:   { $value: '9999',$type: 'borderRadius', $description: 'Círculo — logo, avatar' },
  };
}

function buildTypography() {
  return {
    'display-lg': {
      $value: { fontFamily: 'Inter', fontWeight: '800', fontSize: '28', lineHeight: '1.1' },
      $type: 'typography',
      $description: 'Título principal (Login, Onboarding)',
    },
    'heading-md': {
      $value: { fontFamily: 'Inter', fontWeight: '600', fontSize: '18', lineHeight: 'AUTO' },
      $type: 'typography',
      $description: 'AppBar title',
    },
    'body-lg': {
      $value: { fontFamily: 'Inter', fontWeight: '400', fontSize: '15', lineHeight: '1.4' },
      $type: 'typography',
      $description: 'Body padrão, subtítulos de tela',
    },
    'body-md': {
      $value: { fontFamily: 'Inter', fontWeight: '500', fontSize: '14', lineHeight: 'AUTO' },
      $type: 'typography',
      $description: 'Texto de botões sociais, links',
    },
    'body-sm': {
      $value: { fontFamily: 'Inter', fontWeight: '600', fontSize: '13', lineHeight: 'AUTO' },
      $type: 'typography',
      $description: 'Link secundário (esqueceu a senha)',
    },
    'label-md': {
      $value: { fontFamily: 'Inter', fontWeight: '400', fontSize: '12', lineHeight: 'AUTO' },
      $type: 'typography',
      $description: 'Input labels, divisor de seção',
    },
    'button': {
      $value: { fontFamily: 'Inter', fontWeight: '600', fontSize: '15', lineHeight: 'AUTO' },
      $type: 'typography',
      $description: 'OxButton — variantes primary/secondary/danger',
    },
  };
}

function buildComponents() {
  return {
    // Sizing
    'button/height':        { $value: '54',  $type: 'sizing',       $description: 'OxButton height (todas as variantes)' },
    'button/padding-h':     { $value: '24',  $type: 'spacing',      $description: 'OxButton padding horizontal' },
    'button/border-width':  { $value: '1.5', $type: 'borderWidth',  $description: 'Botões outlined (secondary/danger)' },
    'input/height':         { $value: '56',  $type: 'sizing',       $description: 'Social buttons (_SocialButton)' },
    'input/border-width':   { $value: '1',   $type: 'borderWidth',  $description: 'Input border padrão' },
    'input/border-focus':   { $value: '1.5', $type: 'borderWidth',  $description: 'Input border focused' },
    'logo/size':            { $value: '110', $type: 'sizing',       $description: 'Logo circular na tela de login' },
    'divider/thickness':    { $value: '1',   $type: 'borderWidth' },

    // Shadows (formato Tokens Studio)
    'shadow/button-glow': {
      $value: [{ x: '0', y: '6', blur: '20', spread: '0', color: '{colors.primaryGlow}', type: 'dropShadow' }],
      $type: 'boxShadow',
      $description: 'Sombra do OxButton primary',
    },
    'shadow/logo-glow': {
      $value: [{ x: '0', y: '8', blur: '32', spread: '4', color: '{colors.primaryGlow}', type: 'dropShadow' }],
      $type: 'boxShadow',
      $description: 'Sombra do logo na login screen',
    },

    // Opacity
    'opacity/disabled': { $value: '0.45', $type: 'opacity', $description: 'OxButton desabilitado' },
  };
}

// ─── Main ─────────────────────────────────────────────────────────────────────

const colorsSrc    = readFileSync(SRC.colors,    'utf8');
const gradientsSrc = readFileSync(SRC.gradients, 'utf8');

const tokens = {
  global: {
    colors:         parseColors(colorsSrc),
    gradients:      parseGradients(gradientsSrc),
    spacing:        buildSpacing(),
    'border-radius': buildBorderRadius(),
    typography:     buildTypography(),
    components:     buildComponents(),
  },
};

const outDir = dirname(OUTPUT);
if (!existsSync(outDir)) mkdirSync(outDir, { recursive: true });

writeFileSync(OUTPUT, JSON.stringify(tokens, null, 2), 'utf8');

// ─── Report ───────────────────────────────────────────────────────────────────

const g = tokens.global;
const counts = Object.fromEntries(
  Object.entries(g).map(([k, v]) => [k, Object.keys(v).length])
);

console.log(`\n✓  Tokens exportados → ${OUTPUT}`);
console.log('\nResumo:');
for (const [group, count] of Object.entries(counts)) {
  console.log(`   ${group.padEnd(18)} ${count} tokens`);
}
console.log('\nComo importar no Figma:');
console.log('  1. Instale o plugin gratuito "Tokens Studio for Figma"');
console.log('  2. Tokens Studio > Settings > Load tokens from file');
console.log(`  3. Selecione: ${OUTPUT}`);
console.log('  4. Clique em "Apply to selection" para vincular tokens às camadas');
console.log('\nDica: use a aba "Variables" do Figma (Figma 2024+) ou deixe o');
console.log('      Tokens Studio sincronizar automaticamente via GitHub/GitLab.\n');
