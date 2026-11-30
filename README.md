# 🗄️ Florável — Arquitetura de Banco de Dados & Segurança (LGPD)

Repositório dedicado à modelagem relacional, scripts SQL, decisões arquiteturais e controles de segurança de dados da plataforma **Florável** (Saúde Emocional Materna B2C & Corporativo B2B ESG).

> 🔗 **Ecossistema:** [Front-end (`Froravel-Front`)](https://github.com/floravelprojeto/Froravel-Front) · [Back-end (`floravel-backend-api`)](https://github.com/floravelprojeto/floravel-backend-api) · [Plataforma Oficial](https://www.floravel.com.br)

---

## 📑 Índice

1. [☁️ Hospedagem & Ambientes](#️-hospedagem--ambientes)
2. [🏛️ Decisões de Modelagem & Engenharia](#️-decisões-de-modelagem--engenharia)
3. [🔐 Criptografia, Segurança & LGPD](#-criptografia-segurança--lgpd)
4. [📐 Diagrama Entidade-Relacionamento (ER)](#-diagrama-entidade-relacionamento-er)
5. [📋 Catálogo Completo das 21 Tabelas](#-catálogo-completo-das-21-tabelas)
6. [📂 Scripts SQL Inclusos](#-scripts-sql-inclusos)

---

## ☁️ Hospedagem & Ambientes

| Ambiente | SGBD | Onde Roda | Isolamento de Rede |
| :--- | :--- | :--- | :--- |
| **Produção** | **MySQL 8.0** (`utf8mb4_unicode_ci`) | **AWS EC2 (Ubuntu Linux)** | Porta `3306` restrita a `127.0.0.1` — **sem acesso externo público** |
| **Testes Automatizados** | **H2 In-Memory** | Pipeline CI / Maven (`./mvnw test`) | Banco efêmero isolado por execução (`87` testes JUnit 5) |

> **Por que não expor a porta `3306`?** Apenas a API Spring Boot (executada na mesma instância EC2) se comunica com o MySQL via loopback local (`127.0.0.1:3306`), reduzindo drasticamente a superfície de ataque.

---

## 🏛️ Decisões de Modelagem & Engenharia

1. **Chaves Primárias UUID v4 (`VARCHAR(36)`):**
   * Todas as entidades usam UUID v4 gerado pela aplicação (`GenerationType.UUID`), impedindo ataques de enumeração sequencial (`/api/maes/1`, `/2`, `/3`...) e facilitando futura distribuição.
2. **Portabilidade da Conta no B2B (`maes` × `licencas_colaboradoras`):**
   * A tabela `maes` **não possui** coluna `empresa_id`.
   * O vínculo corporativo existe apenas em `licencas_colaboradoras.mae_id`, permitindo que a mãe mantenha seu histórico clínico e emocional mesmo se mudar de emprego.
3. **Índices Compostos Orientados a Consulta:**
   * `idx_licencas_busca (empresa_id, status)` e `idx_licencas_k_anonimato (empresa_id, status, departamento)` aceleram o painel RH e o cálculo de K-Anonimato.
   * `idx_cartas_rh_empresa (empresa_id, data_envio)` e `idx_cartas_rh_mae (mae_id, data_envio)` otimizam a ordenação cronológica das cartas corporativas.
   * `idx_resgates_mae (mae_id, data_resgate)` acelera o histórico de vouchers da Lojinha de Flores.
4. **Integridade Transacional (`@Transactional`):**
   * Operações críticas (ex.: débito em `maes.saldo_flores` + criação de `resgates_flores`, ou ativação de licença B2B) rodam em transação atômica ACID.

---

## 🔐 Criptografia, Segurança & LGPD

| Camada | Tecnologia / Técnica | Onde é Aplicado |
| :--- | :--- | :--- |
| **Senhas** | **BCrypt** (`spring-security-crypto`) | `usuarios.senha` (hash adaptativo com salt único por usuário) |
| **Dados em Repouso** | **AES-256-GCM** (`AesGcmAttributeConverter`) | Criptografia autenticada com IV aleatório de 12 bytes por registro em dados clínicos/sensíveis |
| **Minimização de CPF** | **Máscara + Hash SHA-256** | `maes` e `psicologos` armazenam apenas `cpf_mascarado` + `cpf_hash` para unicidade sem guardar o CPF puro |
| **Privacidade B2B** | **K-Anonimato ($K \ge 5$)** | Consultas corporativas do RH agrupam departamentos com menos de 5 colaboradoras ativas |
| **Firewall de Identidade** | **Omissão de `mae_id` em DTOs RH** | O RH nunca visualiza dados clínicos individuais ou o `mae_id` na listagem de licenças |
| **Salvaguarda Legal** | **ECA Art. 17** | Tabela dedicada `responsaveis_legais` vinculada à mãe menor de idade |

---

## 📐 Diagrama Entidade-Relacionamento (ER)

```mermaid
erDiagram
    usuarios ||--o| maes : "possui perfil"
    usuarios ||--o| psicologos : "possui perfil CRP"
    usuarios ||--o{ tokens_confirmacao_email : "verifica e-mail"
    usuarios ||--o{ tokens_recuperacao_senha : "recupera senha"
    maes ||--o{ resgates_flores : "troca saldo"
    maes ||--o| responsaveis_legais : "ECA Art. 17"
    maes ||--o| onboarding_mae : "preferências"
    maes ||--o{ triagem_edimburgo : "avaliações EPDS"
    triagem_edimburgo ||--o{ respostas_edimburgo : "respostas"
    maes ||--o{ agendamentos : "agenda"
    psicologos ||--o{ agendamentos : "atende"
    agendamentos ||--o| salas_reuniao : "gera sala"
    rodas_de_conversa ||--o{ participantes_roda : "participantes"
    maes |o--o{ licencas_colaboradoras : "ativa convite (opcional)"
    maes |o--o{ cartas_rh : "envia carta (opcional)"
    empresas ||--o{ licencas_colaboradoras : "emite convites"
    empresas ||--o{ cartas_rh : "recebe cartas"
    usuarios }o--o| empresas : "somente gestor RH"
```

> **Cadastro B2C independente & Firewall LGPD:** Uma mãe pode se cadastrar normalmente **sem vínculo com nenhuma empresa** (a relação com `licencas_colaboradoras` e `cartas_rh` é `0..N`, opcional). Além disso, **empresas não têm acesso às mães nem a dados clínicos individuais** — o RH visualiza apenas licenças emitidas e indicadores agregados com K-Anonimato ($K \ge 5$).

---

## 📋 Catálogo Completo das 21 Tabelas

### 1. Identidade, Autenticação & Contas
| Tabela | Finalidade |
| :--- | :--- |
| `usuarios` | Conta base (`id`, `nome`, `email`, `senha` BCrypt, `tipo_perfil` `MAE\|PSICOLOGO\|RH`, `empresa_id`, `email_verificado`, `codigo_publico`, `foto_url`) |
| `tokens_confirmacao_email` | Códigos OTP temporários para confirmação de e-mail no cadastro |
| `tokens_recuperacao_senha` | Códigos temporários com expiração para redefinição segura de senha |

### 2. Perfis, Salvaguarda & Gamificação
| Tabela | Finalidade |
| :--- | :--- |
| `maes` | Perfil da mãe (`usuario_id`, `data_nascimento`, `cpf_mascarado`, `cpf_hash`, `identidade_verificada_gov`, `menor_idade_sinalizada_clinico`, `status_salvaguarda`, `saldo_flores`) |
| `responsaveis_legais` | Dados e consentimento do responsável legal de mães menores de 18 anos (ECA Art. 17) |
| `onboarding_mae` | Respostas do questionário inicial de acolhimento |
| `psicologos` | Perfil clínico (`usuario_id`, `crp`, `especialidades`, `abordagem`, `selos`, `medalhas_conquistadas`, `atendimentos_sociais_count`) |
| `resgates_flores` | Histórico de trocas no Clube de Flores (`mae_id`, `recompensa_id`, `titulo`, `custo`, `codigo_voucher` único `FLR-XXXXXX`, `data_resgate`) |

### 3. Fluxo Clínico, Triagem & Comunidade
| Tabela | Finalidade |
| :--- | :--- |
| `triagem_edimburgo` | Registro consolidado da Escala de Edimburgo (EPDS), pontuação e nível de risco |
| `respostas_edimburgo` | Respostas individuais por questão da triagem EPDS |
| `agendamentos` | Sessões agendadas entre mães e psicólogas (status, data/hora, modalidade) |
| `salas_reuniao` | Salas de acolhimento ao vivo vinculadas aos agendamentos |
| `rodas_de_conversa` | Rodas temáticas comunitárias conduzidas por profissionais |
| `participantes_roda` | Inscrições e presença das mães nas rodas de conversa |
| `feedbacks_plataforma` | Avaliações gerais sobre a experiência na Florável |
| `feedbacks_reuniao` | Avaliações pós-sessão / pós-roda |
| `denuncias` | Canal de denúncias, contexto e moderação de segurança |
| `transacoes_pagamento` | Registro de transações/planos vinculados à plataforma |

### 4. Ecossistema Corporativo B2B (ESG)
| Tabela | Finalidade |
| :--- | :--- |
| `empresas` | Empresas parceiras do Florável Corporate (`nome`, `cnpj` único, `status`, `data_cadastro`) |
| `licencas_colaboradoras` | Convites corporativos (`empresa_id`, `mae_id`, `departamento`, `token_convite` `FLR-B2B-*`, `status` `PENDENTE\|ATIVADA\|REVOGADA`) |
| `cartas_rh` | Cartas de solicitação de apoio no trabalho enviadas pelas mães corporativas ao RH (`categoria`, `assunto`, `mensagem`, `anonima`, `status`, `resposta_rh`) |

---

## 📂 Scripts SQL Inclusos

```text
banco-dados-floravel/
├── README.md
└── sql/
    ├── schema_floravel_completo.sql                  # Schema base completo (MySQL 8.0)
    ├── schema_rh_corporate.sql                       # Módulo corporativo B2B (empresas e licenças)
    ├── floraveldb_completo_com_rh.sql                # Schema consolidado B2C + B2B
    ├── schema_flores_e_cartas_rh.sql                 # Atualização incremental: Flores + Cartas ao RH
    └── schema_novas_funcionalidades_sem_comentarios.sql
```
