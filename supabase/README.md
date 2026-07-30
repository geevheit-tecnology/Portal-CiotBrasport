# Supabase

Use `supabase/migrations/001_initial_schema.sql` no SQL Editor do projeto:

1. Abra Supabase > SQL Editor > New query.
2. Cole o conteudo da migration.
3. Execute.

Variaveis ja recebidas:

```env
SUPABASE_URL=https://afflxkbvxiktzaqjxqio.supabase.co
SUPABASE_PUBLISHABLE_KEY=sb_publishable_UqETdEU9ovWOz5yo9CpR-Q_uQxRpfMz
```

Para o backend Go persistir dados, configure `DATABASE_URL` no ambiente. A CLI gerou a base do pooler:

```env
DATABASE_URL=postgresql://postgres.afflxkbvxiktzaqjxqio:SENHA_DO_BANCO@aws-0-us-east-1.pooler.supabase.com:5432/postgres
SUPABASE_SERVICE_ROLE_KEY=...
```

Nunca exponha `SUPABASE_SERVICE_ROLE_KEY` no Flutter ou em qualquer build publico.

Com `DATABASE_URL` ausente, o backend inicia em modo memoria para desenvolvimento local. Com `DATABASE_URL`
presente, ele usa GORM/Postgres para TAC, viagens, CIOT, logs e auditoria.
