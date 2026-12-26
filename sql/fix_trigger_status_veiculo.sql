-- =============================================================
-- fix_trigger_status_veiculo.sql
-- Corrige o trigger TRG_LOCACAO_AU_STATUS_VEICULO
--
-- Problema: a condicao original misturava AND e OR sem parenteses.
-- Pela precedencia dos operadores, qualquer UPDATE em uma locacao
-- ativa liberava o veiculo (STATUS_VEICULO = 'DISPONIVEL'), mesmo
-- sem a locacao ter sido encerrada.
--
-- Correcao: o veiculo so e liberado quando o status novo e
-- CONCLUIDA ou CANCELADA e o status antigo nao era nenhum dos dois.
-- =============================================================

USE locadora_db;

DROP TRIGGER IF EXISTS TRG_LOCACAO_AU_STATUS_VEICULO;

DELIMITER $$

CREATE TRIGGER TRG_LOCACAO_AU_STATUS_VEICULO
AFTER UPDATE ON LOCACAO
FOR EACH ROW
BEGIN
    IF NEW.STATUS_LOCACAO IN ('CONCLUIDA', 'CANCELADA')
       AND OLD.STATUS_LOCACAO NOT IN ('CONCLUIDA', 'CANCELADA') THEN
        UPDATE VEICULO
           SET STATUS_VEICULO = 'DISPONIVEL'
         WHERE ID_VEICULO = NEW.FK_VEICULO;
    END IF;
END$$

DELIMITER ;

-- =============================================================
-- Teste (executa dentro de uma transacao e desfaz no final)
-- Resultado esperado: '1_antes' = LOCADO e '2_depois' = LOCADO
-- Ajuste os IDs para uma locacao ATIVA e o veiculo dela.
-- =============================================================

START TRANSACTION;

UPDATE VEICULO SET STATUS_VEICULO = 'LOCADO' WHERE ID_VEICULO = 16;

CREATE TEMPORARY TABLE T_TESTE (ETAPA VARCHAR(30), STATUS_VEICULO VARCHAR(20));

INSERT INTO T_TESTE
SELECT '1_antes', STATUS_VEICULO FROM VEICULO WHERE ID_VEICULO = 16;

UPDATE LOCACAO SET OBSERVACAO = 'teste' WHERE ID_LOCACAO = 15;

INSERT INTO T_TESTE
SELECT '2_depois', STATUS_VEICULO FROM VEICULO WHERE ID_VEICULO = 16;

SELECT * FROM T_TESTE;

DROP TEMPORARY TABLE T_TESTE;
ROLLBACK;
