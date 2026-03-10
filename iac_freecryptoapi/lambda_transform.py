import awswrangler as wr
import pandas as pd
import logging
import boto3
import json
import re
from datetime import datetime

logger = logging.getLogger()
logger.setLevel(logging.INFO)
s3_client = boto3.client('s3')

def lambda_handler(event, context):
    try:
        # 1. IDENTIFICAÇÃO DO ARQUIVO
        detail = event.get('detail', event)
        bucket = detail.get('bucket', {}).get('name')
        key = detail.get('object', {}).get('key')

        if not bucket or not key or "full_market_data" not in key:
            return {"status": "ignored"}

        # 2. LEITURA MANUAL (Garante que não haverá achatamento de colunas)
        logger.info(f"Lendo Bronze: s3://{bucket}/{key}")
        response = s3_client.get_object(Bucket=bucket, Key=key)
        # Carregamos o JSON como um dicionário Python puro
        file_content = json.loads(response['Body'].read().decode('utf-8'))
        
        # 3. TRANSFORMAÇÃO DA LISTA EM LINHAS
        # Pegamos a lista que está dentro da chave 'data'
        raw_list = file_content.get('data', [])
        
        if not raw_list:
            return {"status": "empty", "message": "Nenhum dado na chave 'data'"}

        # Criamos o DataFrame diretamente da lista de dicionários
        # Isso garante que cada item da lista vire uma linha (Row)
        df = pd.DataFrame(raw_list)
        logger.info(f"DataFrame criado com {len(df)} linhas.")

        # 4. LIMPEZA E TIPAGEM (ESSENCIAL PARA O ATHENA)
        # Removemos duplicatas de símbolos no mesmo arquivo, se houver
        df.drop_duplicates(subset=['symbol'], keep='last', inplace=True)

        # Forçamos a conversão de tipos para evitar HIVE_BAD_DATA
        numeric_cols = [
            "last", "lowest", "highest", "daily_change_percentage", 
            "last_btc", "price", "volume24h", "marketCap"
        ]
        
        for col in numeric_cols:
            if col in df.columns:
                # Converte para numérico, erros viram NaN, depois preenchemos com 0
                df[col] = pd.to_numeric(df[col], errors="coerce").fillna(0.0).astype(float)

        # Tratamento de Data/Timestamp
        if 'timestamp_ingestion' in df.columns:
            df['timestamp_ingestion'] = pd.to_datetime(df['timestamp_ingestion'])
        
        df["symbol"] = df["symbol"].astype("string")

        # 5. SALVAMENTO EM PARQUET (CAMADA SILVER)
        now = datetime.now()
        year, month, day = now.year, f"{now.month:02d}", f"{now.day:02d}"
        
        # Extração do timestamp do nome do arquivo original para manter o vínculo
        timestamp_match = re.search(r'(\d{6})', key)
        file_ts = timestamp_match.group(1) if timestamp_match else now.strftime('%H%M%S')
        
        output_path = f"s3://{bucket}/silver/market_data/year={year}/month={month}/day={day}/full_market_data_{file_ts}.parquet"

        logger.info(f"Salvando Silver: {output_path}")
        
        # Salvamos como um arquivo único (dataset=False) para evitar subpastas extras
        wr.s3.to_parquet(
            df=df,
            path=output_path,
            dataset=False
        )

        return {
            "status": "sucesso",
            "registros_processados": len(df),
            "destino": output_path
        }

    except Exception as e:
        logger.error(f"Erro Crítico: {str(e)}")
        raise e