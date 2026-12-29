# Detecção de fraudes em transações financeiras com SQL e Machine Learning

Pipeline de dados que analisa 6,3 milhões de transações de um banco fictício, identifica padrões de fraude e classifica as operações em risco alto, médio ou baixo. Ao final, uma árvore de decisão é treinada e comparada com as regras definidas na análise.

**Resultado:** nos dias de teste (21 a 31), a regra original da base identificou 0,4% das fraudes, minhas regras em SQL 8% e a árvore de decisão 20%. Das transações que a árvore sinalizou, 92% eram de fato fraude.

## Problema

Em transferências instantâneas, o dinheiro sai em segundos. O desafio é sinalizar as transações suspeitas antes disso, sem acusar muitas normais por engano.

## Dados

- **Fonte:** [PaySim (Kaggle)](https://www.kaggle.com/datasets/ealaxi/paysim1).
- Dados fictícios gerados por um simulador de transações de dinheiro pelo celular. Não são dados de Pix, mas representam operações semelhantes a transferências instantâneas.
- **Volume:** 6.362.620 transações em 743 passos horários (31 dias).

**Limitações identificadas:**
- As colunas de saldo apresentam inconsistências nas fraudes, conforme aviso da própria fonte.
- Os clientes quase não se repetem, impossibilitando análises consistentes de histórico.

## Exploração dos dados

A análise revelou quatro padrões principais:

1. **Tipo de transação:** todas as 8.213 fraudes ocorreram em TRANSFER ou CASH_OUT.
2. **Horário:** a proporção de fraudes é maior durante a madrugada. Às 5h, por exemplo, chega a 22,3%, contra 0,05% às 19h. Esse padrão pode ser uma característica do simulador, não necessariamente de fraudes reais.
3. **Valor:** a média das transações fraudulentas é aproximadamente 8 vezes maior que a das normais.
4. **Histórico:** as contas de origem e destino quase não se repetem, limitando a identificação de padrões pelo histórico dos clientes.

A hora foi calculada com `step % 24`. Como o PaySim não informa o horário de início da simulação, esse valor representa a posição no ciclo de 24 horas, não necessariamente a hora real do relógio.

## Pipeline de dados

Arquitetura em três camadas, utilizando dbt e DuckDB:

| Camada | Transformação | Registros |
|---|---|---:|
| Bronze | Carregamento dos dados originais | 6.362.620 |
| Silver | Remoção das colunas de saldo e de 16 fraudes com valor zero, que não movem dinheiro (restam 8.197 fraudes) | 6.362.604 |
| Gold | Classificação das transações em risco alto, médio ou baixo | 6.362.604 |

### Regras de classificação

Definidas a partir dos padrões identificados na exploração:

- **Alto:** TRANSFER ou CASH_OUT, valor acima de 1 milhão e horário entre 3h e 6h.
- **Médio:** mesmos tipos e valor, nos horários 2h e 7h.
- **Baixo:** demais transações.

### Resultados das regras

| Risco | Fraudes | Normais | Proporção de fraude |
|---|---:|---:|---:|
| Alto | 454 | 80 | 85,02% |
| Médio | 233 | 209 | 52,71% |
| Baixo | 7.510 | 6.354.118 | 0,12% |

As regras identificaram 687 das 8.197 fraudes consideradas, com 289 alarmes falsos. A regra original do simulador (`isFlaggedFraud`) identificou apenas 16.

**Fraudes não identificadas:** das 7.510 que ficaram com risco baixo, 2.019 tinham valor acima de 1 milhão, mas ocorreram fora dos horários definidos. As outras 5.491 tinham valor de até 1 milhão. Ampliar a regra para qualquer horário aumentaria muito os alarmes falsos: aproximadamente 63 transações normais para cada fraude identificada.

## Machine Learning

Após a criação das regras, treinei uma árvore de decisão com Python, pandas e scikit-learn para avaliar se o modelo conseguiria identificar mais fraudes utilizando as mesmas informações.

- **Dados:** TRANSFER e CASH_OUT da camada Silver.
- **Variáveis:** tipo de transação, valor e hora.
- **Saldo:** as quatro colunas foram excluídas devido às inconsistências documentadas na fonte dos dados.
- **Divisão temporal:** treino nos dias 1 a 20 e teste nos dias 21 a 31.
- **Profundidade:** comparei `max_depth` 3 e 5 em uma validação temporal (dias 1 a 15 para treino e 16 a 20 para validação). Os resultados foram próximos, e escolhi profundidade 5.

### Resultados no conjunto de teste

| Abordagem | Fraudes identificadas | Alarmes falsos | Recall | Precision |
|---|---:|---:|---:|---:|
| Árvore de decisão | 569 | 48 | 19,9% | 92,2% |
| Minhas regras | 238 | 46 | 8,3% | 83,8% |
| Regra original | 10 | 0 | 0,4% | 100% |

O modelo identificou mais que o dobro de fraudes em comparação com minhas regras, mantendo precision de 92,2%. Apesar da melhora, ainda deixou passar aproximadamente 80% das fraudes.

**Limitações:** os dados são simulados, o período final apresenta poucas transações normais e as regras foram definidas com base na exploração do mês inteiro, incluindo o período de teste.

*Recall representa a proporção de fraudes identificadas entre todas as fraudes existentes. Precision representa a proporção de fraudes reais entre as transações sinalizadas.*

## O que a árvore aprendeu

Versão resumida: mostra o caminho principal, não a árvore inteira.

```mermaid
flowchart TD
    A{"Hora simulada entre 2h e 7h?"}
    A -->|sim| B{"Valor acima de 754 mil?"}
    A -->|não| C["Na maioria, normal. Marca alguns casos de valor alto, principalmente saques"]
    B -->|não| D["Normal"]
    B -->|sim| E{"Tipo da transação?"}
    E -->|saque| F["FRAUDE"]
    E -->|transferência| G{"Até as 6h?"}
    G -->|sim| H["FRAUDE"]
    G -->|não| I["Normal"]
```

A árvore chegou sozinha a um padrão parecido com o das regras (madrugada e valor alto), mas com um corte de valor menor: 754 mil, em vez de 1 milhão. A saída completa aparece ao rodar `train_model.py`.

## Dashboard

Feito no Power BI. [Ver em PDF](dashboard/dashboard-pix.pdf).

![Dashboard: totais, fraude por hora e nível de risco](dashboard/page1.png)

![Dashboard: comparação das regras com a árvore de decisão](dashboard/page2.png)

## Testes de qualidade

Foram implementados 10 testes com `dbt test`, incluindo:

- Verificação de valores nulos em colunas obrigatórias.
- Validação dos tipos de transação e dos valores de `isFraud` e `risk_level`.
- Verificação da ausência de transações com valor zero após a limpeza.
- Validação do intervalo de `step` (1 a 744).

## Como executar

1. Clone o repositório.
2. Baixe o CSV do [PaySim no Kaggle](https://www.kaggle.com/datasets/ealaxi/paysim1) e coloque-o na pasta principal.
3. Crie o ambiente virtual e instale as dependências:

```powershell
python -m venv .venv
.venv\Scripts\Activate.ps1
pip install dbt-duckdb pandas scikit-learn
```

4. Execute o pipeline e os testes:

```powershell
cd pix_fraud
dbt run
dbt test
```

5. Volte à pasta principal e treine o modelo:

```powershell
cd ..
python train_model.py
```

## Tecnologias

SQL · DuckDB · dbt · Python · pandas · scikit-learn
