# Portal CIOT TAC Agregado

Esta entrega inicial cria a aplicacao sem persistencia em banco e sem integracao real Roadcard, conforme combinado.

## Entregue

- Backend Go/Gin com JWT, BCrypt, CORS, logger Zap e camadas por dominio.
- Gateway Roadcard isolado em `internal/roadcard`.
- Fluxos em memoria para login, TAC, viagem, emissao, cancelamento, encerramento, logs e auditoria.
- Frontend Flutter Web com Material 3, Riverpod, GoRouter, Dio, tema claro/escuro e telas operacionais.
- Dockerfiles, Compose, NGINX e scripts.

## Proxima etapa

- Aplicar `supabase/migrations/001_initial_schema.sql` no Supabase.
- Conectar autenticacao/usuarios reais ao PostgreSQL/Supabase.
- Expandir repositórios PostgreSQL para contas TAC, settings, sessions e refresh tokens.
- Substituir `SandboxClient` por cliente Roadcard/Pamcard homologacao.
- Gerar Swagger completo a partir dos handlers.
