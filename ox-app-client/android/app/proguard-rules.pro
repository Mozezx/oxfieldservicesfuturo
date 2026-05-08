# flutter_stripe: push provisioning (carteira / Google Pay) é opcional.
# O R8 não encontra estas classes no classpath — ignorar avisos (ver missing_rules.txt do AGP).
-dontwarn com.stripe.android.pushProvisioning.**
