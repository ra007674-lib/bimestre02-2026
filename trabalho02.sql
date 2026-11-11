-- Trabalho 02 - Functions no PostgreSQL (PL/pgSQL)
-- Disciplina: Gestão de Banco de Dados
-- Aluno: Winkas Moreira do Amaral
-- RA: 007674

ALTER TABLE venda ADD COLUMN IF NOT EXISTS venda_comissionado BOOLEAN DEFAULT FALSE;


CREATE OR REPLACE FUNCTION fn_status_venda(p_venda_id INT)
RETURNS TEXT AS $$
DECLARE
    v_codigo        TEXT;
    v_total         NUMERIC(10, 2);
    v_comissionado  BOOLEAN;
    v_vendedor      TEXT;
BEGIN
    SELECT v.venda_codigo, v.venda_total, v.venda_comissionado, f.funcionario_nome
      INTO v_codigo, v_total, v_comissionado, v_vendedor
      FROM venda v
      JOIN funcionario f ON f.funcionario_id = v.funcionario_id
     WHERE v.venda_id = p_venda_id;

    IF NOT FOUND THEN
        RETURN 'Venda não encontrada!';
    END IF;

    IF COALESCE(v_comissionado, FALSE) THEN
        RETURN 'Venda ' || v_codigo || ' (R$ ' || v_total::TEXT || ') de '
               || v_vendedor || ' - Comissão já paga';
    ELSE
        RETURN 'Venda ' || v_codigo || ' (R$ ' || v_total::TEXT || ') de '
               || v_vendedor || ' - Comissão pendente';
    END IF;
END;
$$ LANGUAGE plpgsql;

SELECT fn_status_venda(1);
SELECT fn_status_venda(999);
SELECT v.venda_codigo, fn_status_venda(v.venda_id) FROM venda v;


CREATE OR REPLACE FUNCTION fn_total_vendas_funcionario(
    p_func_id  INT,
    p_data_ini TIMESTAMP,
    p_data_fim TIMESTAMP
)
RETURNS NUMERIC(12, 2) AS $$
DECLARE
    v_total NUMERIC(12, 2);
BEGIN
    IF p_data_ini > p_data_fim THEN
        RAISE EXCEPTION 'Período inválido: data inicial (%) maior que a final (%)',
                        p_data_ini, p_data_fim;
    END IF;

    SELECT COALESCE(SUM(venda_total), 0.00)
      INTO v_total
      FROM venda
     WHERE funcionario_id = p_func_id
       AND venda_data_criacao >= p_data_ini
       AND venda_data_criacao <= p_data_fim;

    RETURN v_total;
END;
$$ LANGUAGE plpgsql;

SELECT fn_total_vendas_funcionario(1, '2026-01-01 00:00:00', '2026-12-31 23:59:59');
SELECT fn_total_vendas_funcionario(99, '2026-01-01 00:00:00', '2026-12-31 23:59:59');
SELECT f.funcionario_nome,
       fn_total_vendas_funcionario(f.funcionario_id, '2026-01-01 00:00:00', '2026-12-31 23:59:59') AS total_vendido
  FROM funcionario f;


CREATE OR REPLACE FUNCTION fn_comissionar_funcionario(
    p_func_id  INT,
    p_data_ini TIMESTAMP,
    p_data_fim TIMESTAMP
)
RETURNS NUMERIC(12, 2) AS $$
DECLARE
    v_ativo      BOOLEAN;
    v_perc       NUMERIC(5, 2);
    v_valor      NUMERIC(10, 2);
    v_acumulado  NUMERIC(12, 2) := 0;
    reg          RECORD;

    cr_vendas CURSOR (c_func_id INT, c_ini TIMESTAMP, c_fim TIMESTAMP) IS
        SELECT venda_id, venda_total
          FROM venda
         WHERE funcionario_id = c_func_id
           AND venda_data_criacao >= c_ini
           AND venda_data_criacao <= c_fim
           AND (venda_comissionado IS FALSE OR venda_comissionado IS NULL);
BEGIN
    SELECT funcionario_ativo, COALESCE(funcionario_comissao, 0.00)
      INTO v_ativo, v_perc
      FROM funcionario
     WHERE funcionario_id = p_func_id;

    IF NOT FOUND THEN
        RAISE NOTICE 'Funcionário % não encontrado. Nenhuma comissão gerada.', p_func_id;
        RETURN 0.00;
    END IF;

    IF NOT COALESCE(v_ativo, FALSE) THEN
        RAISE NOTICE 'Funcionário % está inativo. Nenhuma comissão gerada.', p_func_id;
        RETURN 0.00;
    END IF;

    OPEN cr_vendas(p_func_id, p_data_ini, p_data_fim);
    LOOP
        FETCH cr_vendas INTO reg;
        EXIT WHEN NOT FOUND;

        v_valor := (reg.venda_total * v_perc) / 100;

        INSERT INTO comissao (
            funcionario_id, comissao_valor, comissao_ativo,
            comissao_data_criacao, comissao_data_atualizacao
        ) VALUES (
            p_func_id, v_valor, TRUE, NOW(), NOW()
        );

        UPDATE venda SET venda_comissionado = TRUE WHERE venda_id = reg.venda_id;

        v_acumulado := v_acumulado + v_valor;
    END LOOP;
    CLOSE cr_vendas;

    RETURN v_acumulado;
END;
$$ LANGUAGE plpgsql;

SELECT fn_comissionar_funcionario(1, '2026-01-01 00:00:00', '2026-12-31 23:59:59');
SELECT fn_comissionar_funcionario(99, '2026-01-01 00:00:00', '2026-12-31 23:59:59');
SELECT * FROM comissao;
SELECT venda_id, venda_codigo, venda_comissionado FROM venda;


CREATE OR REPLACE FUNCTION fn_resumo_vendas_funcionarios(
    p_data_ini TIMESTAMP,
    p_data_fim TIMESTAMP
)
RETURNS TABLE (
    r_funcionario        TEXT,
    r_qtd_vendas         BIGINT,
    r_total_vendido      NUMERIC,
    r_comissao_estimada  NUMERIC
) AS $$
BEGIN
    IF p_data_ini > p_data_fim THEN
        RAISE EXCEPTION 'Período inválido: data inicial (%) maior que a final (%)',
                        p_data_ini, p_data_fim;
    END IF;

    RETURN QUERY
    SELECT f.funcionario_nome::TEXT,
           COUNT(v.venda_id),
           COALESCE(SUM(v.venda_total), 0.00),
           ROUND(COALESCE(SUM(v.venda_total), 0.00) * COALESCE(f.funcionario_comissao, 0.00) / 100, 2)
      FROM funcionario f
      LEFT JOIN venda v
             ON v.funcionario_id = f.funcionario_id
            AND v.venda_data_criacao >= p_data_ini
            AND v.venda_data_criacao <= p_data_fim
     GROUP BY f.funcionario_id, f.funcionario_nome, f.funcionario_comissao
     ORDER BY 3 DESC;
END;
$$ LANGUAGE plpgsql;

SELECT * FROM fn_resumo_vendas_funcionarios('2026-01-01 00:00:00', '2026-12-31 23:59:59');
