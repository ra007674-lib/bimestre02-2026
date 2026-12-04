/* =====================================================================
   TRIGGER + LOG DA TABELA PRINCIPAL (consulta)
   Banco: clinica_vet
   Aluno: Winkas Moreira do Amaral        RA: 007674

   TABELA PRINCIPAL ESCOLHIDA: consulta
   Motivo: é o centro do negócio. Liga animal e veterinário, e é dela
   que partem os serviços cobrados (item_consulta). Mudanças de status
   (AGENDADA -> REALIZADA/CANCELADA) e de diagnóstico precisam de
   rastreabilidade.

   Executar DEPOIS do script do trabalho01.sql (tabelas já criadas).
   ===================================================================== */

-- 1) TABELA DE LOG ----------------------------------------------------
-- Sem FK para consulta, de propósito: o log precisa continuar existindo
-- mesmo depois que a consulta for excluída.
CREATE TABLE consulta_log (
    id_log         SERIAL       PRIMARY KEY,
    operacao       VARCHAR(10)  NOT NULL,
    data_hora_log  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    usuario_bd     VARCHAR(60)  NOT NULL DEFAULT CURRENT_USER,
    id_consulta    INTEGER      NOT NULL,
    dados_antigos  JSONB,
    dados_novos    JSONB,
    CONSTRAINT ck_consulta_log_operacao
        CHECK (operacao IN ('INSERT', 'UPDATE', 'DELETE'))
);

-- 2) FUNÇÃO DO TRIGGER ------------------------------------------------
CREATE OR REPLACE FUNCTION fn_log_consulta()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO consulta_log (operacao, id_consulta, dados_antigos, dados_novos)
        VALUES ('INSERT', NEW.id_consulta, NULL, to_jsonb(NEW));
        RETURN NEW;

    ELSIF TG_OP = 'UPDATE' THEN
        -- só registra se algo realmente mudou
        IF to_jsonb(OLD) IS DISTINCT FROM to_jsonb(NEW) THEN
            INSERT INTO consulta_log (operacao, id_consulta, dados_antigos, dados_novos)
            VALUES ('UPDATE', NEW.id_consulta, to_jsonb(OLD), to_jsonb(NEW));
        END IF;
        RETURN NEW;

    ELSIF TG_OP = 'DELETE' THEN
        INSERT INTO consulta_log (operacao, id_consulta, dados_antigos, dados_novos)
        VALUES ('DELETE', OLD.id_consulta, to_jsonb(OLD), NULL);
        RETURN OLD;
    END IF;

    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- 3) TRIGGER ----------------------------------------------------------
CREATE TRIGGER trg_log_consulta
AFTER INSERT OR UPDATE OR DELETE ON consulta
FOR EACH ROW
EXECUTE FUNCTION fn_log_consulta();

-- 4) TESTES -----------------------------------------------------------
-- 4.1) INSERT: nova consulta
INSERT INTO consulta (data_hora, motivo, id_animal, id_veterinario)
VALUES ('2026-12-10 10:00', 'Teste trigger', 1, 1);

-- 4.2) UPDATE: consulta 9 (estava AGENDADA) passa a REALIZADA
UPDATE consulta
SET status = 'REALIZADA',
    diagnostico = 'Dermatite controlada'
WHERE id_consulta = 9;

-- 4.3) DELETE: remove a consulta de teste
DELETE FROM consulta WHERE motivo = 'Teste trigger';

-- 4.4) Conferir o log
SELECT id_log,
       operacao,
       TO_CHAR(data_hora_log, 'DD/MM/YYYY HH24:MI:SS') AS data_hora,
       usuario_bd,
       id_consulta,
       dados_antigos ->> 'status' AS status_antigo,
       dados_novos   ->> 'status' AS status_novo
FROM consulta_log
ORDER BY id_log;


/* =====================================================================
   TRIGGERS FUNCIONAIS (REGRAS DE NEGÓCIO)
   Diferente do log, estas triggers VALIDAM e CORRIGEM os dados antes de
   gravar (BEFORE). Se a regra for violada, a operação é bloqueada.
   ===================================================================== */

-- 5) REGRAS DA TABELA consulta ----------------------------------------
--    a) consulta REALIZADA precisa ter diagnóstico preenchido
--    b) consulta REALIZADA ou CANCELADA não pode voltar para AGENDADA
CREATE OR REPLACE FUNCTION fn_valida_consulta()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.status = 'REALIZADA'
       AND (NEW.diagnostico IS NULL OR TRIM(NEW.diagnostico) = '') THEN
        RAISE EXCEPTION 'Consulta REALIZADA exige diagnóstico (consulta %).',
                        COALESCE(NEW.id_consulta, 0);
    END IF;

    IF TG_OP = 'UPDATE'
       AND OLD.status IN ('REALIZADA', 'CANCELADA')
       AND NEW.status = 'AGENDADA' THEN
        RAISE EXCEPTION 'Consulta % já está % e não pode voltar para AGENDADA.',
                        OLD.id_consulta, OLD.status;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_valida_consulta
BEFORE INSERT OR UPDATE ON consulta
FOR EACH ROW
EXECUTE FUNCTION fn_valida_consulta();

-- 6) REGRAS DA TABELA item_consulta -----------------------------------
--    a) não permite lançar serviço em consulta CANCELADA
--    b) se o valor_cobrado vier vazio, usa o valor_base do serviço
CREATE OR REPLACE FUNCTION fn_valida_item_consulta()
RETURNS TRIGGER AS $$
DECLARE
    v_status      consulta.status%TYPE;
    v_valor_base  servico.valor_base%TYPE;
BEGIN
    SELECT status INTO v_status
    FROM consulta
    WHERE id_consulta = NEW.id_consulta;

    IF v_status = 'CANCELADA' THEN
        RAISE EXCEPTION 'Não é possível lançar serviço na consulta % (CANCELADA).',
                        NEW.id_consulta;
    END IF;

    IF NEW.valor_cobrado IS NULL THEN
        SELECT valor_base INTO v_valor_base
        FROM servico
        WHERE id_servico = NEW.id_servico;

        NEW.valor_cobrado := v_valor_base;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_valida_item_consulta
BEFORE INSERT ON item_consulta
FOR EACH ROW
EXECUTE FUNCTION fn_valida_item_consulta();

-- 7) TESTES DAS TRIGGERS FUNCIONAIS -----------------------------------
-- 7.1) Deve FALHAR: marcar como REALIZADA sem diagnóstico
DO $$
BEGIN
    UPDATE consulta SET status = 'REALIZADA', diagnostico = NULL
    WHERE id_consulta = 10;
EXCEPTION WHEN raise_exception THEN
    RAISE NOTICE 'BLOQUEADO (esperado): %', SQLERRM;
END $$;

-- 7.2) Deve FALHAR: reabrir consulta cancelada (consulta 8)
DO $$
BEGIN
    UPDATE consulta SET status = 'AGENDADA' WHERE id_consulta = 8;
EXCEPTION WHEN raise_exception THEN
    RAISE NOTICE 'BLOQUEADO (esperado): %', SQLERRM;
END $$;

-- 7.3) Deve FALHAR: lançar serviço em consulta cancelada (consulta 8)
DO $$
BEGIN
    INSERT INTO item_consulta (id_consulta, id_servico, quantidade, valor_cobrado)
    VALUES (8, 1, 1, 120.00);
EXCEPTION WHEN raise_exception THEN
    RAISE NOTICE 'BLOQUEADO (esperado): %', SQLERRM;
END $$;

-- 7.4) Deve FUNCIONAR: valor_cobrado nulo recebe o valor_base (R$ 70,00)
INSERT INTO item_consulta (id_consulta, id_servico, quantidade, valor_cobrado)
VALUES (4, 3, 1, NULL);

SELECT id_consulta, id_servico, valor_cobrado
FROM item_consulta
WHERE id_consulta = 4 AND id_servico = 3;

-- 7.5) Deve FUNCIONAR e ser LOGADO: update válido com diagnóstico
UPDATE consulta
SET status = 'REALIZADA', diagnostico = 'Fratura dentária tratada'
WHERE id_consulta = 10;

SELECT id_log, operacao, id_consulta,
       dados_antigos ->> 'status' AS status_antigo,
       dados_novos   ->> 'status' AS status_novo
FROM consulta_log
WHERE id_consulta = 10;
