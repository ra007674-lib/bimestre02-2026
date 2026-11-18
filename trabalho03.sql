-- ============================================================
-- Gestão de Banco de Dados — PostgreSQL | 2º Bimestre / 2026
-- Trabalho Prático 03 — Operadores e Funções SQL
-- Aluno RA: 007674
-- Banco: Sistema de Almoxarifado (Setor, Colaborador, Produto, Transacao)
-- ============================================================


-- ============================================================
-- COMPLEMENTO DE DADOS (garante retorno em todas as consultas)
-- ============================================================

INSERT INTO setor (nome)
SELECT 'Almoxarifado'
WHERE NOT EXISTS (SELECT 1 FROM setor WHERE nome = 'Almoxarifado');

INSERT INTO setor (nome)
SELECT 'Compras'
WHERE NOT EXISTS (SELECT 1 FROM setor WHERE nome = 'Compras');

INSERT INTO colaborador (nome, matricula, email, id_setor, ativo, data_cadastro)
SELECT 'maria aparecida souza', 'MAT-0001', 'maria.souza@empresa.com.br',
       (SELECT id_setor FROM setor WHERE nome = 'Almoxarifado'), TRUE,
       NOW() - INTERVAL '2 years'
WHERE NOT EXISTS (SELECT 1 FROM colaborador WHERE matricula = 'MAT-0001');

INSERT INTO colaborador (nome, matricula, email, id_setor, ativo, data_cadastro)
SELECT 'JOAO PEDRO LIMA', 'MAT-0002', NULL,
       (SELECT id_setor FROM setor WHERE nome = 'Compras'), TRUE,
       NOW() - INTERVAL '8 months'
WHERE NOT EXISTS (SELECT 1 FROM colaborador WHERE matricula = 'MAT-0002');

INSERT INTO produto (codigo, descricao, categoria, preco_unitario, estoque_atual, estoque_minimo, ativo)
SELECT 'PRD-0001', 'Papel A4 75g resma 500 folhas', 'Papelaria', 27.90, 4, 10, TRUE
WHERE NOT EXISTS (SELECT 1 FROM produto WHERE codigo = 'PRD-0001');

INSERT INTO produto (codigo, descricao, categoria, preco_unitario, estoque_atual, estoque_minimo, ativo)
SELECT 'PRD-0002', 'Detergente neutro 500ml', 'Limpeza', 3.49, 2, 12, TRUE
WHERE NOT EXISTS (SELECT 1 FROM produto WHERE codigo = 'PRD-0002');

INSERT INTO produto (codigo, descricao, categoria, preco_unitario, estoque_atual, estoque_minimo, ativo)
SELECT 'PRD-0003', 'Caneta esferográfica azul', 'Papelaria', 1.75, 150, 50, TRUE
WHERE NOT EXISTS (SELECT 1 FROM produto WHERE codigo = 'PRD-0003');

INSERT INTO produto (codigo, descricao, categoria, preco_unitario, estoque_atual, estoque_minimo, ativo)
SELECT 'PRD-0004', 'Papel toalha pacote 2 rolos', 'Limpeza', 12.30, 30, 8, TRUE
WHERE NOT EXISTS (SELECT 1 FROM produto WHERE codigo = 'PRD-0004');

INSERT INTO transacao (id_produto, id_colaborador, tipo, quantidade, data_hora)
SELECT p.id_produto, c.id_colaborador, 'SAIDA', 3, NOW() - INTERVAL '5 days'
FROM produto p
CROSS JOIN colaborador c
WHERE p.codigo = 'PRD-0001'
  AND c.matricula = 'MAT-0001'
  AND NOT EXISTS (
      SELECT 1 FROM transacao t
      WHERE t.id_produto = p.id_produto
        AND t.id_colaborador = c.id_colaborador
        AND t.data_hora >= NOW() - INTERVAL '30 days'
  );

INSERT INTO transacao (id_produto, id_colaborador, tipo, quantidade, data_hora)
SELECT p.id_produto, c.id_colaborador, 'ENTRADA', 20, NOW() - INTERVAL '2 days'
FROM produto p
CROSS JOIN colaborador c
WHERE p.codigo = 'PRD-0002'
  AND c.matricula = 'MAT-0002'
  AND NOT EXISTS (
      SELECT 1 FROM transacao t
      WHERE t.id_produto = p.id_produto
        AND t.id_colaborador = c.id_colaborador
        AND t.data_hora >= NOW() - INTERVAL '30 days'
  );


-- ============================================================
-- BLOCO A — OPERADORES LÓGICOS E DE COMPARAÇÃO
-- ============================================================

-- Questão 1: Precedência lógica com parênteses [AND, OR, ( )]
-- Regra de negócio: listar produtos das categorias 'Limpeza' OU 'Papelaria'
-- que estejam com estoque igual ou abaixo do mínimo (necessitam reposição).
-- Sem os parênteses, o AND seria avaliado antes do OR, e a consulta retornaria
-- TODOS os produtos de 'Limpeza' (mesmo com estoque suficiente) somados aos
-- produtos de 'Papelaria' com estoque baixo, gerando um resultado incorreto.
SELECT
    codigo,
    descricao,
    categoria,
    estoque_atual,
    estoque_minimo
FROM produto
WHERE (categoria = 'Limpeza' OR categoria = 'Papelaria')
  AND estoque_atual <= estoque_minimo;


-- Questão 2: Negação e verificação de nulos [NOT, NOT IN, IS NULL]
-- Regra de negócio: localizar colaboradores que NÃO pertencem ao setor
-- Almoxarifado e que ainda estão SEM e-mail cadastrado (coluna opcional),
-- para que o setor responsável complete o cadastro.
SELECT
    id_colaborador,
    nome,
    matricula,
    email
FROM colaborador
WHERE id_setor NOT IN (SELECT id_setor FROM setor WHERE nome = 'Almoxarifado')
  AND NOT (email IS NOT NULL)
  AND email IS NULL;


-- Questão 3: Intervalos inclusivos e listas [BETWEEN, IN]
-- Regra de negócio: identificar produtos de preço intermediário (entre R$ 5,00
-- e R$ 50,00, inclusive) pertencentes às categorias 'Papelaria' ou 'Limpeza',
-- para uma cotação de compra consolidada.
SELECT
    codigo,
    descricao,
    categoria,
    preco_unitario
FROM produto
WHERE preco_unitario BETWEEN 5.00 AND 50.00
  AND categoria IN ('Papelaria', 'Limpeza');


-- ============================================================
-- BLOCO B — BUSCAS TEXTUAIS COM PADRÕES
-- ============================================================

-- Questão 4 (a): Busca case-insensitive com curinga [ILIKE, %]
-- Regra de negócio: localizar qualquer produto cuja descrição contenha o termo
-- "papel" em qualquer posição, ignorando maiúsculas e minúsculas.
SELECT
    codigo,
    descricao
FROM produto
WHERE descricao ILIKE '%papel%';

-- Questão 4 (b): Curinga de caractere único [_]
-- Regra de negócio: filtrar códigos de produto no padrão fixo 'PRD-' seguido
-- de exatamente 4 caracteres (ex.: PRD-0001), descartando códigos fora do padrão.
SELECT
    codigo,
    descricao
FROM produto
WHERE codigo LIKE 'PRD-____';


-- ============================================================
-- BLOCO C — FUNÇÕES MATEMÁTICAS E DE TEXTO
-- ============================================================

-- Questão 5: Simulação numérica e arredondamentos [ROUND, TRUNC, CEIL, FLOOR]
-- Regra de negócio: simular um reajuste de 7,35% no preço dos produtos,
-- comparando o valor original, o arredondado e o truncado em duas casas.
SELECT
    codigo,
    preco_unitario                          AS preco_original,
    preco_unitario * 1.0735                 AS preco_reajustado_bruto,
    ROUND(preco_unitario * 1.0735, 2)       AS preco_reajustado_round,
    TRUNC(preco_unitario * 1.0735, 2)       AS preco_reajustado_trunc,
    CEIL(preco_unitario * 1.0735)           AS preco_reajustado_teto,
    FLOOR(preco_unitario * 1.0735)          AS preco_reajustado_piso
FROM produto;


-- Questão 6 (a): Classificação por módulo [MOD]
-- Regra de negócio: dividir os produtos em dois lotes de conferência de
-- inventário, conforme o id seja par (Lote A) ou ímpar (Lote B).
SELECT
    id_produto,
    descricao,
    CASE
        WHEN MOD(id_produto, 2) = 0 THEN 'Lote A (par)'
        ELSE 'Lote B (ímpar)'
    END AS lote_conferencia
FROM produto
ORDER BY id_produto;

-- Questão 6 (b): Sorteio de registro ativo [ORDER BY RANDOM() LIMIT 1]
-- Regra de negócio: sortear um produto ativo para conferência física de estoque.
SELECT
    codigo,
    descricao,
    estoque_atual
FROM produto
WHERE ativo = TRUE
ORDER BY RANDOM()
LIMIT 1;


-- Questão 7: Concatenação, padronização e extração de strings
--            [CONCAT, UPPER, INITCAP, SPLIT_PART]
-- Regra de negócio: montar a identificação do produto para etiquetas
-- (código + descrição, com proteção contra NULL), padronizar a caixa do nome
-- dos colaboradores e extrair a parte numérica do código do produto.
SELECT
    CONCAT(p.codigo, ' - ', UPPER(COALESCE(p.descricao, 'SEM DESCRICAO')), ' (', COALESCE(p.categoria, 'Sem categoria'), ')') AS etiqueta_produto,
    SPLIT_PART(p.codigo, '-', 2)                                                                                              AS numero_codigo,
    INITCAP(c.nome)                                                                                                           AS colaborador_padronizado
FROM produto p
CROSS JOIN (SELECT nome FROM colaborador ORDER BY id_colaborador LIMIT 1) c
ORDER BY p.codigo;


-- ============================================================
-- BLOCO D — FUNÇÕES DE DATA/HORA E FORMATAÇÃO
-- ============================================================

-- Questão 8: Extração temporal e janela de período
--            [EXTRACT, NOW() - INTERVAL]
-- Regra de negócio: listar as movimentações de estoque dos últimos 30 dias,
-- exibindo ano, mês, dia da semana e hora em que cada uma ocorreu.
SELECT
    id_transacao,
    tipo,
    quantidade,
    EXTRACT(YEAR FROM data_hora)  AS ano,
    EXTRACT(MONTH FROM data_hora) AS mes,
    EXTRACT(DOW FROM data_hora)   AS dia_da_semana,
    EXTRACT(HOUR FROM data_hora)  AS hora
FROM transacao
WHERE data_hora >= NOW() - INTERVAL '30 days';


-- Questão 9: Tempo decorrido e projeção futura [AGE, NOW(), + INTERVAL]
-- Regra de negócio: calcular há quanto tempo cada colaborador está cadastrado
-- e projetar a data da próxima revisão cadastral (1 ano após o cadastro).
SELECT
    nome,
    data_cadastro,
    AGE(NOW(), data_cadastro)                 AS tempo_de_cadastro,
    data_cadastro + INTERVAL '1 year'         AS proxima_revisao_cadastral
FROM colaborador;


-- Questão 10: Relatório gerencial formatado [INNER JOIN, TO_CHAR, LPAD]
-- Regra de negócio: relatório de movimentações com o nome do produto e do
-- colaborador responsável, data no padrão brasileiro, valor total em reais
-- e número da transação padronizado com zeros à esquerda.
SELECT
    LPAD(t.id_transacao::TEXT, 6, '0')                                              AS numero_transacao,
    TO_CHAR(t.data_hora, 'DD/MM/YYYY')                                              AS data_movimentacao,
    p.descricao                                                                     AS produto,
    INITCAP(c.nome)                                                                 AS responsavel,
    t.tipo                                                                          AS tipo_movimentacao,
    t.quantidade                                                                    AS quantidade_movimentada,
    CONCAT('R$ ', REPLACE(TO_CHAR(t.quantidade * p.preco_unitario, 'FM9999999990.00'), '.', ',')) AS valor_total
FROM transacao t
INNER JOIN produto p     ON p.id_produto = t.id_produto
INNER JOIN colaborador c ON c.id_colaborador = t.id_colaborador
ORDER BY t.data_hora DESC;
