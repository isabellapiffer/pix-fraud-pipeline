

-- Pergunta: quantas transações tem o arquivo?
SELECT COUNT(*) FROM 'PS_20174392719_1491204439457_log.csv';
-- Resposta: 6.362.620 transações


-- Pergunta: quais colunas o arquivo tem?
SELECT * FROM 'PS_20174392719_1491204439457_log.csv' LIMIT 5;
-- Resposta: step, type, amount, nameOrig, oldbalanceOrg, newbalanceOrig,
-- nameDest, oldbalanceDest, newbalanceDest, isFraud, isFlaggedFraud



-- Pergunta: quantas vezes cada conta que envia aparece?
SELECT times_appeared, COUNT(*) AS accounts
FROM (
    SELECT nameOrig, COUNT(*) AS times_appeared
    FROM 'PS_20174392719_1491204439457_log.csv'
    GROUP BY nameOrig
)
GROUP BY times_appeared
ORDER BY times_appeared;
-- Resposta: 6.344.009 contas aparecem 1 vez, 9.283 aparecem 2 vezes, 15 aparecem 3 vezes
-- Conclusão: os clientes não têm histórico



-- Pergunta: em quantas linhas o saldo de quem recebe não aumentou o valor recebido?
SELECT COUNT(*)
FROM 'PS_20174392719_1491204439457_log.csv'
WHERE amount > newbalanceDest - oldbalanceDest;
-- Resposta: 4.512.858 (cerca de 71% das transações)
-- Conclusão: as colunas de saldo não são confiáveis (o aviso do Kaggle confirma)




-- Pergunta: qual o valor mínimo, máximo e médio das transações?
SELECT MIN(amount), MAX(amount), AVG(amount)
FROM 'PS_20174392719_1491204439457_log.csv';
-- Resposta: mínimo 0 | máximo 92.445.516,64 | média 179.861,90


-- Pergunta: quantas fraudes aconteceram no mês inteiro?
SELECT COUNT(*)
FROM 'PS_20174392719_1491204439457_log.csv'
WHERE isFraud = 1;
-- Resposta: 8.213 fraudes


-- Pergunta: Em quais tipos a fraude aparece?
SELECT type, COUNT(*)
FROM 'PS_20174392719_1491204439457_log.csv'
WHERE isFraud = 1
GROUP BY type;
-- Resposta: Transfer 4097 | Cash_out 4116




-- Quando foi realizada - buscar algum padrão / momento em que mais acontece.
SELECT step % 24 AS hour_of_day, COUNT(*) AS fraud_count
FROM 'PS_20174392719_1491204439457_log.csv'
WHERE isFraud = 1
GROUP BY hour_of_day
ORDER BY fraud_count DESC;
-- Resposta: as fraudes vão de 274 (às 4h) a 375 (às 10h) por hora do dia.





-- Pergunta: quantas transações acontecem em cada hora do dia, no total?
SELECT step % 24 AS hour_of_day, COUNT(*) AS total_transactions
FROM 'PS_20174392719_1491204439457_log.csv'
GROUP BY hour_of_day
ORDER BY total_transactions DESC;
-- Resposta: mais transações às 19h (647.814), menos às 4h (1.241)




-- Pergunta: qual a porcentagem de fraude em cada hora do dia?
SELECT step % 24 AS hour_of_day,
       SUM(isFraud) AS fraud_count,
       COUNT(*) AS total_transactions,
       fraud_count / total_transactions * 100 AS fraud_percentage
FROM 'PS_20174392719_1491204439457_log.csv'
GROUP BY hour_of_day
ORDER BY fraud_percentage DESC;

-- Resposta:
-- 1. A quantidade de fraudes é parecida em todas as horas do dia: vai de 274 (às 4h) a 375 (às 10h).
-- 2. Já a quantidade total de transações muda muito ao longo do dia:
--    de madrugada é muito baixa (1.241 às 4h, 1.641 às 5h) e à noite é muito alta (647.814 às 19h).
-- 3. Como a porcentagem é fraudes ÷ total de transações × 100, quando o total cai e as fraudes continuam iguais,
--    a porcentagem sobe. Por isso a madrugada tem a maior porcentagem de fraude:
--    5h (22,3%), 4h (22,1%), 3h (16,2%), 6h (10,5%).
-- 4. Nas horas movimentadas, as fraudes se diluem no grande número de transações normais
--    e a porcentagem fica abaixo de 0,1% (ex: 10h com 0,09%, 19h com 0,05%).
-- 5. Conclusão: uma transação feita de madrugada tem muito mais chance de ser fraude.
--    A hora do dia pode ser um sinal de golpe.
-- Limitação: no PaySim, os golpistas agem num ritmo constante a qualquer hora.
--    Não dá para saber se isso vale para golpes reais.



-- Pergunta: as fraudes têm valores diferentes das transações normais?
SELECT isFraud, MIN(amount), MAX(amount), AVG(amount)
FROM 'PS_20174392719_1491204439457_log.csv'
GROUP BY isFraud;
-- Resposta: sim. A média das fraudes (1.467.967) é cerca de 8 vezes maior
-- que a média das transações normais (178.197). O valor alto pode ser um sinal de golpe.




-- Pergunta: quantas fraudes têm valor exatamente 10.000.000?
SELECT COUNT(*)
FROM 'PS_20174392719_1491204439457_log.csv'
WHERE isFraud = 1 AND amount = 10000000;
-- Resposta: 287 fraudes (cerca de 3,5% das 8.213 fraudes). Um valor exato aparecer tantas vezes não parece coincidência.
-- Hipótese: o simulador limita cada fraude a 10 milhões. Se a vítima tem mais que isso,
-- o golpista faz várias transferências de 10 milhões.
-- Transações normais passam desse valor (máximo de 92 milhões), então o limite seria só dos golpistas.
-- Não é comportamento de golpista real, é regra do simulador.


-- Pergunta: quantas fraudes têm valor 0?
SELECT COUNT(*)
FROM 'PS_20174392719_1491204439457_log.csv'
WHERE isFraud = 1 AND amount = 0;
-- Resposta: 16 fraudes (0,2% das 8.213). Fraude de valor 0 não rouba nada.
-- Decisão: remover essas 16 linhas na camada Silver.



-- Pergunta: quantas contas receberam 1 fraude, quantas receberam 2 ou mais?
SELECT times_appeared, COUNT(*) AS accounts
FROM (
    SELECT nameDest, COUNT(*) AS times_appeared
    FROM 'PS_20174392719_1491204439457_log.csv'
    WHERE isFraud = 1
    GROUP BY nameDest
)
GROUP BY times_appeared
ORDER BY times_appeared;
-- Resposta: 8.125 contas receberam 1 fraude e 44 contas receberam 2 fraudes.
-- Nenhuma conta recebeu mais de 2.



-- Pergunta: quantas vítimas sofreram 1 fraude, quantas sofreram 2 ou mais?
SELECT times_appeared, COUNT(*) AS accounts
FROM (
    SELECT nameOrig, COUNT(*) AS times_appeared
    FROM 'PS_20174392719_1491204439457_log.csv'
    WHERE isFraud = 1
    GROUP BY nameOrig
)
GROUP BY times_appeared
ORDER BY times_appeared;

-- Resposta: todas as vítimas aparecem 1 vez só (8.213 contas para 8.213 fraudes).
-- Nenhuma vítima sofreu mais de uma fraude.



-- ETAPA 2 - Regras de golpe definidas
-- 1. Tipo: só analisar TRANSFER e CASH_OUT
-- 2. Horário: opção A (3h a 6h) ou opção B (2h a 7h). Testar as duas na etapa 3
-- 3. Valor: acima de 1.000.000



-- PRÓXIMO: etapa 3 - testar cada regra (quantas fraudes pega, quantas normais marca por engano)

-- Pergunta: entre as transações TRANSFER e CASH_OUT, quantas são fraude e quantas são normais?
SELECT isFraud, COUNT (*)
FROM 'PS_20174392719_1491204439457_log.csv'
WHERE type in ('TRANSFER', 'CASH_OUT')
GROUP BY isFraud;
-- Resposta: pegou todas as 8213 fraudes e marcou 2762196 normais




-- Pergunta: entre as transações das 3h às 6h, quantas são fraude e quantas são normais?
SELECT isFraud, COUNT(*)
FROM 'PS_20174392719_1491204439457_log.csv'
WHERE step % 24 BETWEEN 3 AND 6
GROUP BY isFraud;
-- Resposta: pegou 1324 fraudes e marcou 6985 normais


-- Pergunta: e as transações entre 2h às 7h
SELECT isFraud, COUNT(*)
FROM 'PS_20174392719_1491204439457_log.csv'
WHERE step % 24 BETWEEN 2 AND 7
GROUP BY isFraud;
-- Resposta: pegou 2024 fraudes e marcou 24291 normais


-- Comparação em porcentagem dentro de cada período:
-- Opção A (3h a 6h): 8309 transações, 15,93% fraude e 84,07% normal
-- Opção B (2h a 7h): 26315 transações, 7,69% fraude e 92,31% normal
-- A opção A erra menos, mas pega menos fraudes (1324) que a B (2024)
-- Escolha: decidir depois de testar as regras juntas (tipo + horário + valor)


--Pergunta: entre as transações acima de 1.000.000, quantas são fraude e quantas são normais?

SELECT isFraud, COUNT(*)
FROM 'PS_20174392719_1491204439457_log.csv'
WHERE amount > 1000000
GROUP BY isFraud;

-- Resposta: pegou 2706 fraudes e marcou 127920 normais
-- Em porcentagem: 130626 transações, 2,07% fraude e 97,93% normal



-- Pergunta: com as três regras juntas (TRANSFER ou CASH_OUT, das 3h às 6h, acima de 1.000.000), quantas são fraude e quantas são normais?

SELECT isFraud, COUNT(*)
FROM 'PS_20174392719_1491204439457_log.csv'
WHERE type in ('TRANSFER', 'CASH_OUT') AND step % 24 BETWEEN 3 AND 6 AND amount > 1000000
GROUP BY isFraud;

-- Resposta: pegou 454 fraudes e marcou 80 normais
-- Em porcentagem: 534 transações, 85,02% fraude e 14,98% normal

-- Pergunta: mesma regra, porém entre 2h as 7h:


SELECT isFraud, COUNT(*)
FROM 'PS_20174392719_1491204439457_log.csv'
WHERE type in ('TRANSFER', 'CASH_OUT') AND step % 24 BETWEEN 2 AND 7 AND amount > 1000000
GROUP BY isFraud;

-- Comparação com as três regras juntas:
-- Opção A (3h a 6h): 534 transações, 454 fraudes (85,02%) e 80 normais (14,98%)
-- Opção B (2h a 7h): 976 transações, 687 fraudes (70,39%) e 289 normais (29,61%)
-- A opção B pega 233 fraudes a mais e marca 209 normais a mais


-- Escolha: usar as duas com nível de risco (risk_level)
-- Risco alto: TRANSFER ou CASH_OUT, das 3h às 6h, acima de 1.000.000 (85,02% fraude)
-- Risco médio: TRANSFER ou CASH_OUT, às 2h ou 7h, acima de 1.000.000 (52,71% fraude)
-- Cada transação cai em um nível só: as horas de 3 a 6 ficam no alto, e as horas 2 e 7 no médio



-- Pergunta: a regra antiga do banco (isFlaggedFraud = 1) marcou quantas fraudes e quantas normais?
SELECT isFraud, COUNT(*)
FROM 'PS_20174392719_1491204439457_log.csv'
WHERE isFlaggedFraud = 1
GROUP BY isFraud;
-- Resposta: a regra antiga marcou 16 transações, todas fraude (0 normais)
-- A linha isFraud = 0 não aparece porque nenhuma transação normal foi marcada


-- Comparação com a regra antiga do banco:
-- Regra antiga (isFlaggedFraud): pegou 16 das 8213 fraudes (0,19%), com 0 normais marcadas
-- Minha regra (alto + médio): pegou 687 das 8213 fraudes (8,36%), com 289 normais marcadas



-- Pergunta: as fraudes que ficaram em baixo têm valores altos ou baixos?
SELECT MIN(amount), MAX(amount), AVG(amount)
FROM gold_transactions
WHERE risk_level = 'baixo' AND isFraud = 1;

-- Resposta: valor alto, média de 1.267.890, 7x maior que as normais

SELECT COUNT(*)
FROM gold_transactions
WHERE risk_level = 'baixo' AND isFraud = 1 AND amount > 1000000;
-- Resposta: das 7510 fraudes classificadas com risco baixo (as que as regras não pegaram):
-- 2019 tinham valor acima de 1 milhão, mas não aconteceram de madrugada;
-- 5491 tinham valor de até 1 milhão.


-- Pergunta: entre as transações com risco baixo, TRANSFER ou CASH_OUT, acima de 1.000.000, quantas são fraude e quantas são normais?
SELECT isFraud, COUNT(*)
FROM gold_transactions
WHERE risk_level = 'baixo' AND type in ('TRANSFER', 'CASH_OUT') AND amount > 1000000
GROUP BY isFraud;
-- Resposta: 2019 fraudes e 127512 normais (1,56% fraude, 98,44% normal)
-- Decisão: não criar esse nível. Para pegar as 2019 fraudes, ele marcaria cerca de 63 normais para cada fraude.