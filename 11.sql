DROP TABLE IF EXISTS historico_partidas CASCADE;
DROP TABLE IF EXISTS partidas CASCADE;
DROP TABLE IF EXISTS modalidades CASCADE;
DROP TABLE IF EXISTS jogadores CASCADE;



-- CREATE TABLES


CREATE TABLE jogadores (
    id SERIAL PRIMARY KEY,
    nickname VARCHAR(50) NOT NULL UNIQUE,
    email VARCHAR(150) NOT NULL UNIQUE,
    senha VARCHAR(100) NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'Ativo',
    data_cadastro TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT jogadores_status_check
        CHECK (status IN ('Ativo', 'Inativo', 'Banido'))
);


CREATE TABLE modalidades (
    id SERIAL PRIMARY KEY,
    nome VARCHAR(100) NOT NULL UNIQUE,
    categoria VARCHAR(50) NOT NULL,
    descricao VARCHAR(200)
);


CREATE TABLE partidas (
    id SERIAL PRIMARY KEY,
    titulo VARCHAR(150) NOT NULL,

    modalidade_id INTEGER NOT NULL,
    jogador_id INTEGER NOT NULL,

    data_agendamento TIMESTAMP NOT NULL,
    status VARCHAR(30) NOT NULL DEFAULT 'Agendada',
    data_criacao TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT partidas_modalidade_fk
        FOREIGN KEY (modalidade_id)
        REFERENCES modalidades(id),

    CONSTRAINT partidas_jogador_fk
        FOREIGN KEY (jogador_id)
        REFERENCES jogadores(id),

    CONSTRAINT partidas_status_check
        CHECK (
            status IN (
                'Agendada',
                'Em Andamento',
                'Concluida',
                'Cancelada'
            )
        )
);


CREATE TABLE historico_partidas (
    id SERIAL PRIMARY KEY,

    partida_id INTEGER NOT NULL,
    jogador_id INTEGER NOT NULL,

    acao VARCHAR(100) NOT NULL,
    data_registro TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT historico_partida_fk
        FOREIGN KEY (partida_id)
        REFERENCES partidas(id),

    CONSTRAINT historico_jogador_fk
        FOREIGN KEY (jogador_id)
        REFERENCES jogadores(id)
);



-- INSERTS


INSERT INTO jogadores
(nickname, email, senha, status)
VALUES
('NinjaBR', 'ninja@email.com', '123456', 'Ativo'),
('FuriaPlayer', 'furia@email.com', 'abcdef', 'Ativo'),
('ShadowX', 'shadow@email.com', '7891011', 'Ativo');


INSERT INTO modalidades
(nome, categoria, descricao)
VALUES
('League of Legends', 'MOBA', 'Campeonato de League of Legends'),
('Valorant', 'FPS', 'Campeonato de Valorant'),
('Counter Strike 2', 'FPS', 'Campeonato de Counter Strike 2');



-- FUNCTION PARA VALIDAR PARTIDA

    
CREATE OR REPLACE FUNCTION fn_validar_partida()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_status VARCHAR(20);
BEGIN

    SELECT status
    INTO v_status
    FROM jogadores
    WHERE id = NEW.jogador_id;

    IF v_status IS NULL THEN
        RAISE EXCEPTION
            'Jogador % não existe.',
            NEW.jogador_id;
    END IF;

    IF v_status <> 'Ativo' THEN
        RAISE EXCEPTION
            'Partida não pode ser criada. O jogador % não está ativo.',
            NEW.jogador_id;
    END IF;

    NEW.data_criacao := CURRENT_TIMESTAMP;

    RETURN NEW;
END;
$$;



-- TRIGGER DE VALIDAÇÃO


CREATE OR REPLACE TRIGGER trg_validar_partida
BEFORE INSERT ON partidas
FOR EACH ROW
EXECUTE FUNCTION fn_validar_partida();



--FUNCTION PARA REGISTRAR HISTÓRICO

CREATE OR REPLACE FUNCTION fn_registrar_historico_partida()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN

    INSERT INTO historico_partidas
    (partida_id, jogador_id, acao)
    VALUES
    (
        NEW.id,
        NEW.jogador_id,
        'Partida criada'
    );

    RETURN NEW;
END;
$$;



--TRIGGER DO HISTÓRICO


CREATE OR REPLACE TRIGGER trg_historico_partida
AFTER INSERT ON partidas
FOR EACH ROW
EXECUTE FUNCTION fn_registrar_historico_partida();



--INSERÇÃO DAS PARTIDAS


INSERT INTO partidas
(titulo, modalidade_id, jogador_id, data_agendamento, status)
VALUES
(
    'NinjaBR vs ShadowX',
    1,
    1,
    CURRENT_TIMESTAMP + INTERVAL '2 days',
    'Agendada'
),
(
    'FuriaPlayer vs NinjaBR',
    2,
    2,
    CURRENT_TIMESTAMP + INTERVAL '5 days',
    'Agendada'
),
(
    'ShadowX vs FuriaPlayer',
    3,
    3,
    CURRENT_TIMESTAMP + INTERVAL '10 days',
    'Agendada'
);



--FUNCTION DE BUSCA DE JOGADORES


CREATE OR REPLACE FUNCTION fn_buscar_jogadores(
    p_termo TEXT
)
RETURNS TABLE (
    id INTEGER,
    nickname VARCHAR(50),
    email VARCHAR(150),
    status VARCHAR(20)
)
LANGUAGE plpgsql
AS $$
BEGIN

    RETURN QUERY
    SELECT
        j.id,
        j.nickname,
        j.email,
        j.status
    FROM jogadores j
    WHERE
        j.nickname ILIKE '%' || p_termo || '%'
        OR
        j.email ILIKE '%' || p_termo || '%';

END;
$$;



-- 10. VIEW DO PAINEL PRINCIPAL


CREATE OR REPLACE VIEW vw_painel_principal AS
SELECT
    j.nickname,
    p.titulo AS partida,
    m.nome AS modalidade,
    m.categoria,
    p.data_agendamento AS data_partida,
    p.status
FROM partidas p
INNER JOIN jogadores j
    ON p.jogador_id = j.id
INNER JOIN modalidades m
    ON p.modalidade_id = m.id;



--VIEW DO MEU CRONOGRAMA


CREATE OR REPLACE VIEW vw_cronograma_partidas AS
SELECT
    p.id,
    p.titulo AS partida,
    p.status,
    p.data_agendamento,
    GREATEST(
        0,
        (p.data_agendamento::date - CURRENT_DATE)
    ) AS dias_restantes,
    j.nickname
FROM partidas p
INNER JOIN jogadores j
    ON p.jogador_id = j.id
ORDER BY p.data_agendamento ASC;



--12. TESTE DE BUSCA


SELECT *
FROM fn_buscar_jogadores('Ninja');



--TESTE DO PAINEL PRINCIPAL


SELECT *
FROM vw_painel_principal;



--CRONOGRAMA


SELECT *
FROM vw_cronograma_partidas;



--HISTÓRICO

SELECT *
FROM historico_partidas;