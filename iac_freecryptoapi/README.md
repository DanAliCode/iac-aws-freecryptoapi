# 🚀 Crypto Data Pipeline: De Ingestão à Analytics (AWS & Terraform)

Este projeto implementa uma arquitetura de Data Lake serverless na AWS para monitoramento de ativos de criptomoedas em tempo real. O pipeline automatiza a coleta de dados de mercado, transformação de tipos (JSON para Parquet) e disponibiliza as informações para consultas SQL via Amazon Athena.


## 🎯 Objetivo do Projeto
O sistema foi desenhado para resolver o desafio de processar grandes volumes de dados de múltiplos ativos financeiros, garantindo que informações brutas (JSON) sejam convertidas em um formato otimizado para consultas (Parquet). O projeto foca em três pilares:

**Automação**: Processamento agendado e orientado a eventos (S3 Trigger).

**Integridade**: Garantia de tipos de dados numéricos consistentes para cálculos financeiros.

**Performance**: Estratégia de particionamento e deduplicação de registros.


## 🏗️ Arquitetura do Sistema

O fluxo de dados segue a arquitetura de medalhão (Bronze/Silver):

1.  **EventBridge**: Dispara o gatilho (Scheduler) para iniciar a coleta.
2.  **Lambda Ingestion (Bronze)**: Consome a API `freecryptoapi`, consolida batches de 500 ativos e salva em JSON bruto no S3.
3.  **S3 Trigger**: A chegada do arquivo bruto dispara automaticamente a Lambda de Transformação.
4.  **Lambda Transform (Silver)**: Lê o JSON, converte tipos de dados (String -> Double/Datetime) e salva em formato **Apache Parquet**.
5.  **AWS Glue Crawler**: Escaneia a camada Silver para atualizar o catálogo de metadados.
6.  **Amazon Athena**: Interface de Analytics para consultas SQL de alta performance.



---

## 🛠️ Tecnologias Utilizadas

* **Infraestrutura**: Terraform (IaaC)
* **Linguagem**: Python 3.9+
* **Processamento de Dados**: Pandas & AWS Data Wrangler (awswrangler)
* **Storage**: Amazon S3
* **Banco de Dados/Catálogo**: AWS Glue Data Catalog & Athena
* **Segurança**: AWS SSM Parameter Store (para API Keys)

---

## 📁 Estrutura de Arquivos e Funções

### 1. `lambda_market.py` (Ingestion)
* **Função**: Responsável pela camada **Bronze/Raw**.
* **Lógica**: 
    * Lê a lista mestre (`latest_list.json`) do S3 para identificar os símbolos ativos.
    * Realiza chamadas em batches de 25-30 moedas usando o separador `+` (conforme doc da API).
    * Injeta metadados como `timestamp_ingestion`.
    * Consolida todos os retornos em um único arquivo JSON para reduzir o "small file problem".

### 2. `lambda_transform.py` (Silver)
* **Função**: Responsável pela camada **Silver/Curated**.
* **Lógica**:
    * Gatilhado via S3 Event Notification.
    * Utiliza `awswrangler` para manipulação de arquivos Parquet.
    * **Tipagem Forte**: Converte campos como `last`, `lowest` e `highest` de String para `Double`.
    * **Particionamento**: Salva os dados seguindo a estrutura `year/month/day` para otimizar custos de consulta no Athena.

### 3. Terraform (Provisionamento)
* Provisiona automaticamente Buckets S3, Roles IAM com políticas de *Least Privilege*, e as funções Lambda com as camadas (layers) necessárias para o Pandas.

---

## 📊 Camada de Analytics (Athena)

Para garantir que os dados consultados sejam sempre os mais recentes e sem duplicatas, utilizamos uma **View de Deduplicação**:

```sql
CREATE OR REPLACE VIEW v_crypto_deduplicated AS
SELECT *
FROM (
    SELECT *,
           ROW_NUMBER() OVER (
               PARTITION BY symbol 
               ORDER BY timestamp_ingestion DESC
           ) as rn
    FROM "market_data"
)
WHERE rn = 1;
```

### Exemplo de Query: Top Variações do Dia


```sql
SELECT symbol, last, daily_change_percentage
FROM v_crypto_deduplicated
ORDER BY daily_change_percentage DESC;
```
## 🚀 Como Executar
1- Configure suas credenciais AWS.

2- Adicione sua API Key no SSM Parameter Store: /crypto/api_key.

3- Execute terraform init e terraform apply.

4- O Scheduler do EventBridge iniciará o fluxo automaticamente conforme definido.

## 🚀 Como este projeto foi construído
Este pipeline foi desenvolvido seguindo as melhores práticas de Engenharia de Dados na Nuvem, utilizando Python com bibliotecas de alta performance como Pandas e AWS Data Wrangler, além de garantir que toda a infraestrutura seja versionável e segura através de permissões IAM restritivas.