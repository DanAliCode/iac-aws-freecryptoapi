import json
import boto3
import os
import urllib3
from datetime import datetime

http = urllib3.PoolManager()
s3 = boto3.client('s3')
ssm = boto3.client('ssm')

def lambda_handler(event, context):
    try:
        bucket = os.environ['BUCKET_NAME']
        # Busca a chave da API no SSM Parameter Store
        api_key = ssm.get_parameter(Name='/crypto/api_key', WithDecryption=True)['Parameter']['Value']
        headers = {'accept': 'application/json', 'Authorization': f'Bearer {api_key}'}
        
        # 1. Lê a lista mestre (latest_list.json)
        list_path = f"{os.environ['FOLDER_LIST_CRYPTO']}latest_list.json"
        print(f"Lendo lista mestre de: {list_path}")
        list_obj = s3.get_object(Bucket=bucket, Key=list_path)
        crypto_data = json.loads(list_obj['Body'].read().decode('utf-8'))
        
        # Extração baseada na estrutura confirmada: {"result": [...]}
        items_lista = crypto_data.get('result', [])
        symbols = [item['symbol'] for item in items_lista if isinstance(item, dict) and 'symbol' in item]
        
        total_symbols = len(symbols)
        print(f"Total de símbolos encontrados para processar: {total_symbols}")

        if total_symbols == 0:
            return {"status": "Aviso", "message": "Nenhum símbolo encontrado na lista mestre."}

        # 2. Configurações de tempo e particionamento
        now = datetime.now()
        timestamp_file = now.strftime('%H%M%S')
        ingestion_time = now.isoformat() 
        date_partition = f"year={now.year}/month={now.month:02d}/day={now.day:02d}/"
        folder_path = f"{os.environ['FOLDER_MARKET']}{date_partition}"
        
        # 3. Download dos Batches da API
        # Reduzi o batch_size para 25 para evitar URLs excessivamente longas
        batch_size = 25
        created_keys = [] 

        # Limitador opcional para não estourar timeout da Lambda (ex: os primeiros 500)
        symbols_to_process = symbols[:500] 

        for i in range(0, len(symbols_to_process), batch_size):
            batch = symbols_to_process[i:i + batch_size]
            # IMPORTANTE: Usando VÍRGULA como separador para a API
            query = ",".join(batch)
            url = f"https://api.freecryptoapi.com/v1/getData?symbol={query}"
            
            res = http.request('GET', url, headers=headers)
            if res.status == 200:
                batch_data = json.loads(res.data.decode('utf-8'))
                
                # Verifica se a API retornou dados válidos neste batch
                res_items = batch_data.get('result', [])
                if res_items:
                    file_key = f"{folder_path}batch_{i}_{timestamp_file}.json"
                    s3.put_object(Bucket=bucket, Key=file_key, Body=json.dumps(batch_data))
                    created_keys.append(file_key)
                    print(f"Batch {i//batch_size + 1}: Salvo com {len(res_items)} ativos.")
            else:
                print(f"Erro no batch iniciando em {i}: Status {res.status}")

        # 4. Consolidação e Injeção de Metadados
        print(f"Consolidando {len(created_keys)} arquivos temporários...")
        full_data_list = []
        
        for key in created_keys:
            obj = s3.get_object(Bucket=bucket, Key=key)
            content = json.loads(obj['Body'].read().decode('utf-8'))
            
            # Pega a lista de resultados da resposta da API
            items_api = content.get('result', [])
            
            # Se vier apenas um objeto (dicionário) em vez de lista, transformamos em lista
            if isinstance(items_api, dict):
                items_api = [items_api]
            
            for item in items_api:
                if isinstance(item, dict):
                    # Injeção do timestamp necessário para a View do Athena
                    item['timestamp_ingestion'] = ingestion_time
                    full_data_list.append(item)

        # 5. Salva o arquivo final consolidado (Raw/Bronze)
        if full_data_list:
            final_key = f"{folder_path}full_market_data_{timestamp_file}.json"
            s3.put_object(
                Bucket=bucket,
                Key=final_key,
                Body=json.dumps({"total": len(full_data_list), "data": full_data_list}),
                ContentType='application/json'
            )
            print(f"Sucesso! Arquivo final gerado com {len(full_data_list)} registros: {final_key}")
        else:
            print("ERRO: Nenhum dado foi coletado da API.")

        # 6. Limpeza: Deleta os arquivos de batch
        for key in created_keys:
            s3.delete_object(Bucket=bucket, Key=key)

        return {
            "status": "Sucesso",
            "total_processado": len(full_data_list),
            "arquivo_final": final_key if full_data_list else None,
            "timestamp_ingestion": ingestion_time
        }

    except Exception as e:
        print(f"Falha crítica na execução: {str(e)}")
        raise e