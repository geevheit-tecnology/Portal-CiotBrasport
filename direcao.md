Você é um Arquiteto de Software Sênior especialista em Flutter, Golang, PostgreSQL, Docker, Clean Architecture, DDD, APIs REST, sistemas financeiros e integrações críticas.

Seu objetivo é desenvolver um sistema completo chamado:

PORTAL CIOT TAC AGREGADO

Este sistema será utilizado por transportadoras para emissão, gerenciamento e encerramento de CIOT através da API Roadcard/Pamcard (versão 9.2 ou superior).

IMPORTANTE:

Este sistema NÃO possui integração com nenhum TMS.

Ele será totalmente independente.

Todo o sistema deverá ser desenvolvido seguindo padrões Enterprise.

---------------------------------------------------------
STACK OBRIGATÓRIA
---------------------------------------------------------

Frontend

Flutter Web
Material 3
Riverpod
GoRouter
Dio
Responsive Layout
Dark Mode
Light Mode

Backend

Go 1.25+

Gin

GORM

JWT

Refresh Token

Swagger

Zap Logger

PostgreSQL

Docker

Docker Compose

NGINX

Redis (já preparado)

Arquitetura

Clean Architecture

DDD

SOLID

Repository Pattern

Service Layer

Dependency Injection

DTO

Mapper

Factory

Middleware

Validation

Centralized Error Handler

Nenhuma regra de negócio deverá existir no Flutter.

Flutter apenas consome API.

Toda regra ficará no Backend.

---------------------------------------------------------
OBJETIVO
---------------------------------------------------------

Criar um Portal completo para emissão de CIOT TAC Agregado.

O sistema deve controlar todo ciclo de vida do CIOT.

Rascunho

↓

Validação

↓

Emitido

↓

Em Execução

↓

Pagamento

↓

Aguardando Encerramento

↓

Encerrado

---------------------------------------------------------
MÓDULOS
---------------------------------------------------------

1 LOGIN

Login

Logout

Refresh Token

Troca senha

Perfil

Permissões

---------------------------------------------------------

2 DASHBOARD

Cards

CIOT Emitidos

CIOT Ativos

CIOT Encerrados

CIOT Cancelados

Erros Integração

Tempo médio resposta

Gráfico CIOT por dia

Gráfico Status

Últimos eventos

Alertas

---------------------------------------------------------

3 CONFIGURAÇÃO ROADCARD

Tabela Settings

URL Homologação

URL Produção

Usuário

Senha

Token

Timeout

CNPJ Contratante

Filial

As credenciais devem ser criptografadas.

Nunca deixar dados fixos no código.

---------------------------------------------------------

4 CADASTRO TAC

Campos

Nome

CPF

RNTRC

Telefone

Email

CEP

Endereço

Cidade

UF

IBGE

Complemento

Situação

Data cadastro

Fluxo

Salvar

↓

Consultar FindFavored

↓

Existe

↓

Atualiza Local

↓

Não Existe

↓

InsertFavored

↓

Salvar ID Roadcard

---------------------------------------------------------

5 CONTA BANCÁRIA

Cadastro

Banco

Agência

Conta

Tipo

PIX

Fluxo

FindFavoredAccount

InsertFavoredAccount

---------------------------------------------------------

6 VALIDAÇÕES

Antes de qualquer emissão

Validar CPF

Validar RNTRC

FindRNTRC

Validar Placa

FindFleet

Validar CEP

Validar Origem

Validar Destino

Validar Distância

Validar Quantidade Eixos

Validar Datas

Validar Frete

Validar Duplicidade

Nenhum CIOT poderá ser emitido caso exista erro.

---------------------------------------------------------

7 NOVA VIAGEM

Campos

TAC

Placa Cavalo

Placa Implemento

Quantidade Eixos

Origem

Destino

CEP Origem

CEP Destino

Cidade Origem

Cidade Destino

KM

Valor Frete

Data Início

Data Final Prevista

Pagamento

Observações

---------------------------------------------------------

8 EMISSÃO CIOT

Utilizar

InsertTacFreightContract

Salvar

CIOT

Protocolo

Status

JSON Request

JSON Response

Tempo Resposta

Código retorno

Mensagem retorno

---------------------------------------------------------

9 CONSULTA

FindFreightContract

Pesquisa

CIOT

CPF

RNTRC

Placa

Período

Status

---------------------------------------------------------

10 CANCELAMENTO

CancelTrip

Regra

Até 24 horas

Após isso bloquear.

---------------------------------------------------------

11 ENCERRAMENTO

CloseTACFreightContract

Permitir encerrar somente conforme as regras da Roadcard/ANTT e controlar a data final prevista do contrato.

Ao encerrar

Registrar

Data

Usuário

Protocolo

Resposta API

---------------------------------------------------------

12 LOGS

Salvar absolutamente TODAS as integrações.

Endpoint

Headers

Body enviado

Body recebido

Tempo

HTTP

Usuário

IP

Erro

Data

Criar tela para consulta.

---------------------------------------------------------

13 AUDITORIA

Registrar

Login

Logout

Criação

Alteração

Cancelamento

Encerramento

Tudo deverá possuir histórico.

---------------------------------------------------------

BANCO

Criar migrations.

Tabelas

users

roles

permissions

settings

tac

tac_accounts

trips

trip_history

ciots

ciot_history

integration_logs

audit_logs

refresh_tokens

sessions

Criar índices.

Criar Foreign Keys.

Criar Constraints.

Criar Soft Delete.

Criar CreatedAt

UpdatedAt

DeletedAt

---------------------------------------------------------

ROADCARD GATEWAY

Criar uma camada isolada.

internal/roadcard

client.go

auth.go

favored.go

account.go

rntrc.go

fleet.go

trip.go

ciot.go

cancel.go

close.go

validator.go

mapper.go

parser.go

logger.go

Toda comunicação com a Roadcard deverá passar obrigatoriamente por essa camada.

Nunca chamar HTTP diretamente nas regras de negócio.

---------------------------------------------------------

SEGURANÇA

JWT

Refresh Token

BCrypt

Rate Limit

CORS

Helmet

Middleware

Validação

HTTPS Ready

---------------------------------------------------------

DOCKER

Gerar

Dockerfile Backend

Dockerfile Frontend

docker-compose.yml

nginx.conf

---------------------------------------------------------

SCRIPTS

deploy.sh

backup.sh

restore.sh

update.sh

rollback.sh

---------------------------------------------------------

SWAGGER

Gerar documentação completa.

---------------------------------------------------------

OBJETIVO FINAL

Entregar um sistema Enterprise pronto para homologação da Roadcard.

Todo código deverá seguir:

Clean Code

SOLID

DDD

Arquitetura Limpa

Escalável

Modular

Multiempresa (tenant_id preparado)

Código totalmente documentado.

Não utilizar código duplicado.

Não gerar código temporário.

Não utilizar gambiarras.

Gerar estrutura completa de pastas, banco, backend, frontend, documentação e docker.

Sempre que existir uma regra da documentação técnica da Roadcard/Pamcard, ela deverá prevalecer sobre qualquer implementação interna.

O resultado deve ser um produto comercial, preparado para crescer futuramente como um módulo integrado ao ERP de gestão de frotas Geevheit.