-- Atualização incremental: Clube de Flores e Cartas Corporativas (Mãe -> RH)

ALTER TABLE maes
    ADD COLUMN IF NOT EXISTS saldo_flores INT NOT NULL DEFAULT 12;

CREATE TABLE IF NOT EXISTS resgates_flores (
    id VARCHAR(36) NOT NULL PRIMARY KEY,
    mae_id VARCHAR(36) NOT NULL,
    recompensa_id VARCHAR(60) NOT NULL,
    titulo VARCHAR(160) NOT NULL,
    custo INT NOT NULL,
    codigo_voucher VARCHAR(24) NOT NULL UNIQUE,
    data_resgate DATETIME DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_resgates_mae (mae_id, data_resgate)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS cartas_rh (
    id VARCHAR(36) NOT NULL PRIMARY KEY,
    empresa_id VARCHAR(36) NOT NULL,
    mae_id VARCHAR(36) NOT NULL,
    remetente_nome VARCHAR(150) NOT NULL,
    departamento VARCHAR(100),
    categoria VARCHAR(80) NOT NULL,
    assunto VARCHAR(160) NOT NULL,
    mensagem TEXT NOT NULL,
    anonima BOOLEAN NOT NULL DEFAULT FALSE,
    status VARCHAR(30) NOT NULL DEFAULT 'PENDENTE',
    resposta_rh TEXT,
    data_envio DATETIME DEFAULT CURRENT_TIMESTAMP,
    data_resposta DATETIME NULL,
    INDEX idx_cartas_rh_empresa (empresa_id, data_envio),
    INDEX idx_cartas_rh_mae (mae_id, data_envio)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
