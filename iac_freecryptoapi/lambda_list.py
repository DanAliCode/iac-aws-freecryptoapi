import json, boto3, os, urllib3
from datetime import datetime

http = urllib3.PoolManager()
s3 = boto3.client('s3')
ssm = boto3.client('ssm')

def lambda_handler(event, context):
    try:    
        # Pega API Key
        api_key = ssm.get_parameter(Name='/crypto/api_key', WithDecryption=True)['Parameter']['Value']
        headers = {'accept': 'application/json', 'Authorization': f'Bearer {api_key}'}
        
        # Request
        res = http.request('GET', "https://api.freecryptoapi.com/v1/getCryptoList", headers=headers)
        data = json.loads(res.data.decode('utf-8'))
        
        # Salva no S3 (Sempre com o mesmo nome 'latest_list.json' para facilitar para a Lambda 2)
        path = f"{os.environ['FOLDER_LIST_CRYPTO']}latest_list.json"
        s3.put_object(Bucket=os.environ['BUCKET_NAME'], Key=path, Body=json.dumps(data))
        
        return {"status": "Lista atualizada"}
    except Exception as e:
        print(f"Erro: {str(e)}")
        return {"status": "error", "message": str(e)}