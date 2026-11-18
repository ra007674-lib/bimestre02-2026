/* =====================================================================
   TRABALHO PRÁTICO 01 - Gestão de Banco de Dados (PostgreSQL)
   2º Bimestre / 2026
   Aluno: Winkas Moreira do Amaral        RA: 007674

   TEMA: Clínica Veterinária (banco "clinica_vet")

   JUSTIFICATIVA DA ESCOLHA DO TEMA E CONTEXTUALIZAÇÃO DO NEGÓCIO
   ---------------------------------------------------------------------
   Escolhi uma clínica veterinária porque é um negócio de serviços com
   regras claras e relacionamentos naturais entre as entidades: um tutor
   pode ter vários animais, cada animal pertence a uma espécie, os
   atendimentos (consultas) são realizados por veterinários e, em cada
   consulta, podem ser executados vários serviços (exame, vacina, cirurgia
   etc.). Isso gera relações 1:N e N:N, e permite aplicar chaves
   primárias/estrangeiras, restrições de integridade e consultas com JOIN,
   GROUP BY e filtros de forma coerente com a realidade do negócio.

   ===================================================================== */ 

CREATE TABLE tutor (
    id_tutor       SERIAL       PRIMARY KEY,
    nome           VARCHAR(100) NOT NULL,
    cpf            CHAR(11)     NOT NULL UNIQUE,
    telefone       VARCHAR(15)  NOT NULL,
    email          VARCHAR(100) UNIQUE,
    cidade         VARCHAR(60)  NOT NULL DEFAULT 'Belo Horizonte',
    data_cadastro  DATE         NOT NULL DEFAULT CURRENT_DATE,
    CONSTRAINT ck_tutor_cpf CHECK (cpf ~ '^[0-9]{11}$')
);


CREATE TABLE especie (
    id_especie         SERIAL      PRIMARY KEY,
    nome               VARCHAR(40) NOT NULL UNIQUE,
    expectativa_anos   INTEGER     NOT NULL,
    CONSTRAINT ck_especie_expectativa CHECK (expectativa_anos BETWEEN 1 AND 100)
);


CREATE TABLE animal (
    id_animal        SERIAL        PRIMARY KEY,
    nome             VARCHAR(60)   NOT NULL,
    raca             VARCHAR(60)   NOT NULL DEFAULT 'SRD',
    sexo             CHAR(1)       NOT NULL,
    data_nascimento  DATE          NOT NULL,
    peso_kg          NUMERIC(6,2)  NOT NULL,
    ativo            BOOLEAN       NOT NULL DEFAULT TRUE,
    id_tutor         INTEGER       NOT NULL REFERENCES tutor(id_tutor),
    id_especie       INTEGER       NOT NULL REFERENCES especie(id_especie),
    CONSTRAINT ck_animal_sexo CHECK (sexo IN ('M', 'F')),
    CONSTRAINT ck_animal_peso CHECK (peso_kg > 0),
    CONSTRAINT ck_animal_nasc CHECK (data_nascimento <= CURRENT_DATE)
);


CREATE TABLE veterinario (
    id_veterinario  SERIAL       PRIMARY KEY,
    nome            VARCHAR(100) NOT NULL,
    crmv            VARCHAR(15)  NOT NULL UNIQUE,
    especialidade   VARCHAR(60)  NOT NULL DEFAULT 'Clínica geral',
    data_admissao   DATE         NOT NULL,
    ativo           BOOLEAN      NOT NULL DEFAULT TRUE
);


CREATE TABLE servico (
    id_servico   SERIAL        PRIMARY KEY,
    descricao    VARCHAR(80)   NOT NULL UNIQUE,
    categoria    VARCHAR(30)   NOT NULL,
    valor_base   NUMERIC(10,2) NOT NULL,
    CONSTRAINT ck_servico_valor CHECK (valor_base >= 0),
    CONSTRAINT ck_servico_categoria
        CHECK (categoria IN ('Consulta', 'Vacina', 'Exame', 'Cirurgia', 'Estética'))
);


CREATE TABLE consulta (
    id_consulta     SERIAL       PRIMARY KEY,
    data_hora       TIMESTAMP    NOT NULL,
    motivo          VARCHAR(150) NOT NULL,
    diagnostico     VARCHAR(200),
    status          VARCHAR(15)  NOT NULL DEFAULT 'AGENDADA',
    id_animal       INTEGER      NOT NULL REFERENCES animal(id_animal),
    id_veterinario  INTEGER      NOT NULL REFERENCES veterinario(id_veterinario),
    CONSTRAINT ck_consulta_status
        CHECK (status IN ('AGENDADA', 'REALIZADA', 'CANCELADA'))
);


CREATE TABLE item_consulta (
    id_consulta    INTEGER       NOT NULL REFERENCES consulta(id_consulta) ON DELETE CASCADE,
    id_servico     INTEGER       NOT NULL REFERENCES servico(id_servico),
    quantidade     INTEGER       NOT NULL DEFAULT 1,
    valor_cobrado  NUMERIC(10,2) NOT NULL,
    PRIMARY KEY (id_consulta, id_servico),
    CONSTRAINT ck_item_quantidade CHECK (quantidade > 0),
    CONSTRAINT ck_item_valor      CHECK (valor_cobrado >= 0)
);

INSERT INTO tutor (nome, cpf, telefone, email, cidade, data_cadastro) VALUES
('Mariana Souza Lima',     '11122233344', '(31) 99111-0001', 'mariana.lima@email.com',   'Belo Horizonte', '2025-02-10'),
('Carlos Eduardo Pereira', '22233344455', '(31) 99111-0002', 'carlos.pereira@email.com', 'Contagem',       '2025-03-15'),
('Fernanda Alves Rocha',   '33344455566', '(31) 99111-0003', 'fernanda.rocha@email.com', 'Belo Horizonte', '2025-05-02'),
('João Victor Martins',    '44455566677', '(31) 99111-0004', 'joao.martins@email.com',   'Betim',          '2025-06-20'),
('Patrícia Gomes Duarte',  '55566677788', '(31) 99111-0005', 'patricia.duarte@email.com','Belo Horizonte', '2025-08-11'),
('Ricardo Nunes Barbosa',  '66677788899', '(31) 99111-0006', NULL,                       'Nova Lima',      '2025-09-30'),
('Luciana Ferreira Costa', '77788899900', '(31) 99111-0007', 'luciana.costa@email.com',  'Belo Horizonte', '2026-01-18'),
('Thiago Henrique Silva',  '88899900011', '(31) 99111-0008', 'thiago.silva@email.com',   'Contagem',       '2026-03-05');

INSERT INTO especie (nome, expectativa_anos) VALUES
('Cão',     13),
('Gato',    15),
('Coelho',   9),
('Hamster',  3),
('Papagaio',50),
('Tartaruga',40);

INSERT INTO animal (nome, raca, sexo, data_nascimento, peso_kg, id_tutor, id_especie) VALUES
('Thor',    'Labrador',        'M', '2020-04-12', 32.50, 1, 1),
('Mia',     'Siamês',          'F', '2021-09-03',  4.20, 1, 2),
('Bob',     'SRD',             'M', '2019-01-25', 12.80, 2, 1),
('Luna',    'Persa',           'F', '2022-06-17',  3.90, 3, 2),
('Nina',    'Poodle',          'F', '2018-11-08',  7.10, 4, 1),
('Pipoca',  'Mini Lop',        'F', '2023-03-21',  1.80, 5, 3),
('Rocky',   'Bulldog Francês', 'M', '2021-02-14', 13.40, 6, 1),
('Loro',    'Papagaio-verdadeiro','M','2015-07-30', 0.45, 7, 5),
('Mel',     'Golden Retriever','F', '2024-01-09', 24.00, 8, 1),
('Frajola', 'SRD',             'M', '2020-10-02',  5.30, 3, 2);

INSERT INTO veterinario (nome, crmv, especialidade, data_admissao) VALUES
('Dra. Helena Carvalho',  'MG-10234', 'Clínica geral',  '2019-03-01'),
('Dr. Rafael Mendes',     'MG-11876', 'Cirurgia',       '2020-07-15'),
('Dra. Beatriz Santana',  'MG-12990', 'Dermatologia',   '2021-02-10'),
('Dr. André Figueiredo',  'MG-13455', 'Animais exóticos','2022-05-23'),
('Dra. Camila Torres',    'MG-14021', 'Clínica geral',  '2024-08-05');

INSERT INTO servico (descricao, categoria, valor_base) VALUES
('Consulta clínica geral',     'Consulta', 120.00),
('Consulta especializada',     'Consulta', 180.00),
('Vacina antirrábica',         'Vacina',    70.00),
('Vacina V10',                 'Vacina',    95.00),
('Hemograma completo',         'Exame',     85.00),
('Ultrassonografia',           'Exame',    210.00),
('Castração',                  'Cirurgia', 450.00),
('Banho e tosa higiênica',     'Estética',  80.00);

INSERT INTO consulta (data_hora, motivo, diagnostico, status, id_animal, id_veterinario) VALUES
('2026-09-02 09:00', 'Vacinação anual',              'Animal saudável',                  'REALIZADA', 1, 1),
('2026-09-05 10:30', 'Coceira intensa',              'Dermatite alérgica',               'REALIZADA', 3, 3),
('2026-09-10 14:00', 'Castração eletiva',            'Procedimento sem intercorrências', 'REALIZADA', 7, 2),
('2026-09-18 11:00', 'Check-up geral',               'Sem alterações',                   'REALIZADA', 2, 1),
('2026-09-25 15:30', 'Perda de penas',               'Estresse e deficiência nutricional','REALIZADA', 8, 4),
('2026-10-03 09:30', 'Vômito e apatia',              'Gastrite leve',                    'REALIZADA', 4, 5),
('2026-10-14 16:00', 'Vacinação de filhote',         'Animal saudável',                  'REALIZADA', 9, 1),
('2026-10-21 08:30', 'Falta de apetite',             NULL,                               'CANCELADA', 5, 5),
('2026-11-10 10:00', 'Retorno dermatológico',        NULL,                               'AGENDADA',  3, 3),
('2026-11-12 14:30', 'Dente quebrado',               NULL,                               'AGENDADA',  6, 4);

INSERT INTO item_consulta (id_consulta, id_servico, quantidade, valor_cobrado) VALUES
(1, 1, 1, 120.00),
(1, 4, 1,  95.00),
(1, 3, 1,  70.00),
(2, 2, 1, 180.00),
(2, 5, 1,  85.00),
(3, 7, 1, 450.00),
(4, 1, 1, 120.00),
(5, 2, 1, 180.00),
(6, 1, 1, 120.00),
(6, 6, 1, 210.00),
(7, 4, 1,  95.00),
(7, 8, 1,  72.00);   -- 10% de desconto sobre o valor base



-- 3.1) INNER JOIN (4 tabelas): consultas realizadas, com animal, tutor e veterinário
SELECT c.id_consulta,
       TO_CHAR(c.data_hora, 'DD/MM/YYYY HH24:MI') AS data_hora,
       a.nome  AS animal,
       t.nome  AS tutor,
       v.nome  AS veterinario,
       c.motivo
FROM consulta c
JOIN animal      a ON a.id_animal      = c.id_animal
JOIN tutor       t ON t.id_tutor       = a.id_tutor
JOIN veterinario v ON v.id_veterinario = c.id_veterinario
WHERE c.status = 'REALIZADA'
ORDER BY c.data_hora;
 
-- 3.2) GROUP BY + COUNT: quantidade de animais por espécie (inclui espécies sem animais)
SELECT e.nome AS especie,
       COUNT(a.id_animal) AS total_animais
FROM especie e
LEFT JOIN animal a ON a.id_especie = e.id_especie
GROUP BY e.nome
ORDER BY total_animais DESC, e.nome;
 
-- 3.3) GROUP BY + SUM/HAVING: faturamento por veterinário (apenas consultas realizadas)
--      mostrando só quem faturou mais de R$ 300,00
SELECT v.nome AS veterinario,
       COUNT(DISTINCT c.id_consulta)           AS consultas,
       SUM(i.quantidade * i.valor_cobrado)     AS faturamento
FROM veterinario v
JOIN consulta c       ON c.id_veterinario = v.id_veterinario
JOIN item_consulta i  ON i.id_consulta    = c.id_consulta
WHERE c.status = 'REALIZADA'
GROUP BY v.nome
HAVING SUM(i.quantidade * i.valor_cobrado) > 300
ORDER BY faturamento DESC;
 
-- 3.4) GROUP BY por categoria de serviço: quantidade executada e receita
SELECT s.categoria,
       SUM(i.quantidade)                     AS qtde_servicos,
       SUM(i.quantidade * i.valor_cobrado)   AS receita
FROM servico s
JOIN item_consulta i ON i.id_servico = s.id_servico
GROUP BY s.categoria
ORDER BY receita DESC;
 
-- 3.5) Filtro condicional (LIKE + BETWEEN): cães ou gatos nascidos entre 2019 e 2022 com nome iniciado por letra M a T
SELECT a.nome, e.nome AS especie, a.raca, a.data_nascimento, a.peso_kg
FROM animal a
JOIN especie e ON e.id_especie = a.id_especie
WHERE e.nome IN ('Cão', 'Gato')
  AND a.data_nascimento BETWEEN '2019-01-01' AND '2022-12-31'
  AND a.nome ~ '^[M-T]'
ORDER BY a.nome;
 
-- 3.6) Tutores com mais de um animal (GROUP BY + HAVING)
SELECT t.nome AS tutor,
       COUNT(a.id_animal)              AS qtde_animais,
       STRING_AGG(a.nome, ', ' ORDER BY a.nome) AS animais
FROM tutor t
JOIN animal a ON a.id_tutor = t.id_tutor
GROUP BY t.nome
HAVING COUNT(a.id_animal) > 1;
 
-- 3.7) Agenda futura: consultas agendadas (filtro por status e data)
SELECT c.data_hora, a.nome AS animal, v.nome AS veterinario, c.motivo
FROM consulta c
JOIN animal a      ON a.id_animal = c.id_animal
JOIN veterinario v ON v.id_veterinario = c.id_veterinario
WHERE c.status = 'AGENDADA'
  AND c.data_hora >= TIMESTAMP '2026-11-01'
ORDER BY c.data_hora;
 
-- 3.8) Subconsulta: animais acima do peso médio da sua espécie
SELECT a.nome, e.nome AS especie, a.peso_kg
FROM animal a
JOIN especie e ON e.id_especie = a.id_especie
WHERE a.peso_kg > (SELECT AVG(a2.peso_kg)
                   FROM animal a2
                   WHERE a2.id_especie = a.id_especie)
ORDER BY e.nome, a.peso_kg DESC;
 
-- 3.9) Descontos concedidos: itens cobrados abaixo do valor base
SELECT c.id_consulta,
       s.descricao,
       s.valor_base,
       i.valor_cobrado,
       ROUND((1 - i.valor_cobrado / s.valor_base) * 100, 1) AS desconto_percentual
FROM item_consulta i
JOIN servico  s ON s.id_servico  = i.id_servico
JOIN consulta c ON c.id_consulta = i.id_consulta
WHERE i.valor_cobrado < s.valor_base;
 
-- 3.10) Tutores por cidade com ticket total gasto (LEFT JOIN + GROUP BY)
SELECT t.cidade,
       COUNT(DISTINCT t.id_tutor)                         AS tutores,
       COALESCE(SUM(i.quantidade * i.valor_cobrado), 0)   AS total_gasto
FROM tutor t
LEFT JOIN animal a        ON a.id_tutor    = t.id_tutor
LEFT JOIN consulta c      ON c.id_animal   = a.id_animal AND c.status = 'REALIZADA'
LEFT JOIN item_consulta i ON i.id_consulta = c.id_consulta
GROUP BY t.cidade
ORDER BY total_gasto DESC;