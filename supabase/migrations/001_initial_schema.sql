create extension if not exists "pgcrypto";

create table if not exists tenants (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  document text not null,
  status text not null default 'active',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create table if not exists roles (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid references tenants(id),
  name text not null,
  description text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  unique (tenant_id, name)
);

create table if not exists permissions (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  description text,
  created_at timestamptz not null default now()
);

create table if not exists role_permissions (
  role_id uuid not null references roles(id) on delete cascade,
  permission_id uuid not null references permissions(id) on delete cascade,
  primary key (role_id, permission_id)
);

create table if not exists users (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid references tenants(id),
  role_id uuid references roles(id),
  name text not null,
  email text not null unique,
  password_hash text not null,
  status text not null default 'active',
  last_login_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create table if not exists settings (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references tenants(id),
  environment text not null check (environment in ('homologation', 'production')),
  homologation_url text,
  production_url text,
  username_encrypted text,
  password_encrypted text,
  token_encrypted text,
  timeout_seconds integer not null default 30 check (timeout_seconds > 0),
  contractor_cnpj text not null,
  branch_code text,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create table if not exists tac (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references tenants(id),
  roadcard_favored_id text,
  name text not null,
  cpf text not null,
  rntrc text not null,
  phone text,
  email text,
  cep text,
  address text,
  city text,
  uf char(2),
  ibge text,
  complement text,
  status text not null default 'active',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  unique (tenant_id, cpf)
);

create table if not exists tac_accounts (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references tenants(id),
  tac_id uuid not null references tac(id),
  roadcard_account_id text,
  bank_code text,
  agency text,
  account_number text,
  account_digit text,
  account_type text,
  pix_key text,
  status text not null default 'active',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create table if not exists trips (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references tenants(id),
  tac_id uuid not null references tac(id),
  plate text not null,
  trailer_plate text,
  axles integer not null check (axles > 0),
  origin text not null,
  destination text not null,
  origin_cep text,
  destination_cep text,
  origin_city text,
  destination_city text,
  distance_km numeric(12,2) not null check (distance_km > 0),
  freight_value numeric(14,2) not null check (freight_value > 0),
  start_date timestamptz not null,
  expected_end_date timestamptz not null,
  payment_method text,
  notes text,
  status text not null default 'draft',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create table if not exists trip_history (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references tenants(id),
  trip_id uuid not null references trips(id),
  status text not null,
  message text,
  created_by uuid references users(id),
  created_at timestamptz not null default now()
);

create table if not exists ciots (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references tenants(id),
  trip_id uuid not null references trips(id),
  number text,
  protocol text,
  status text not null default 'draft',
  request_json jsonb,
  response_json jsonb,
  response_time_ms integer,
  return_code text,
  return_message text,
  issued_at timestamptz,
  closed_at timestamptz,
  canceled_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  unique (tenant_id, number)
);

create table if not exists ciot_history (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references tenants(id),
  ciot_id uuid not null references ciots(id),
  status text not null,
  protocol text,
  response_json jsonb,
  message text,
  created_by uuid references users(id),
  created_at timestamptz not null default now()
);

create table if not exists integration_logs (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid references tenants(id),
  endpoint text not null,
  method text not null,
  headers_json jsonb,
  request_body jsonb,
  response_body jsonb,
  response_time_ms integer,
  http_status integer,
  user_id uuid references users(id),
  ip_address inet,
  error text,
  created_at timestamptz not null default now()
);

create table if not exists audit_logs (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid references tenants(id),
  user_id uuid references users(id),
  action text not null,
  entity text,
  entity_id uuid,
  before_json jsonb,
  after_json jsonb,
  message text,
  ip_address inet,
  created_at timestamptz not null default now()
);

create table if not exists refresh_tokens (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid references tenants(id),
  user_id uuid not null references users(id),
  token_hash text not null,
  expires_at timestamptz not null,
  revoked_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists sessions (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid references tenants(id),
  user_id uuid not null references users(id),
  refresh_token_id uuid references refresh_tokens(id),
  ip_address inet,
  user_agent text,
  expires_at timestamptz,
  closed_at timestamptz,
  created_at timestamptz not null default now()
);

create index if not exists idx_users_tenant on users(tenant_id) where deleted_at is null;
create index if not exists idx_tac_tenant_cpf on tac(tenant_id, cpf) where deleted_at is null;
create index if not exists idx_tac_tenant_rntrc on tac(tenant_id, rntrc) where deleted_at is null;
create index if not exists idx_trips_tenant_status on trips(tenant_id, status) where deleted_at is null;
create index if not exists idx_trips_tenant_plate on trips(tenant_id, plate) where deleted_at is null;
create index if not exists idx_ciots_tenant_status on ciots(tenant_id, status) where deleted_at is null;
create index if not exists idx_ciots_tenant_number on ciots(tenant_id, number) where deleted_at is null;
create index if not exists idx_integration_logs_tenant_created on integration_logs(tenant_id, created_at desc);
create index if not exists idx_audit_logs_tenant_created on audit_logs(tenant_id, created_at desc);
create index if not exists idx_refresh_tokens_user on refresh_tokens(user_id, expires_at);

alter table tenants enable row level security;
alter table roles enable row level security;
alter table permissions enable row level security;
alter table role_permissions enable row level security;
alter table users enable row level security;
alter table settings enable row level security;
alter table tac enable row level security;
alter table tac_accounts enable row level security;
alter table trips enable row level security;
alter table trip_history enable row level security;
alter table ciots enable row level security;
alter table ciot_history enable row level security;
alter table integration_logs enable row level security;
alter table audit_logs enable row level security;
alter table refresh_tokens enable row level security;
alter table sessions enable row level security;

insert into permissions (code, description) values
  ('dashboard:read', 'Consultar dashboard'),
  ('tac:write', 'Cadastrar e alterar TAC'),
  ('trip:write', 'Cadastrar e alterar viagens'),
  ('ciot:create', 'Emitir CIOT'),
  ('ciot:cancel', 'Cancelar CIOT'),
  ('ciot:close', 'Encerrar CIOT'),
  ('logs:read', 'Consultar logs e auditoria'),
  ('settings:write', 'Configurar Roadcard')
on conflict (code) do nothing;
