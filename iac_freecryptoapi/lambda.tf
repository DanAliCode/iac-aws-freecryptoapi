# Lambda 1: Coleta a lista mestre (Discovery)
data "archive_file" "lambda_list_zip" {
  type        = "zip"
  source_file = "lambda_list.py"
  output_path = "lambda_list.zip"
}

resource "aws_lambda_function" "ingestion_list" {
  filename      = data.archive_file.lambda_list_zip.output_path
  function_name = "crypto_list_ingestion"
  role          = aws_iam_role.lambda_role.arn
  handler       = "lambda_list.lambda_handler"
  runtime       = "python3.12"
  timeout       = 30

  environment {
    variables = {
      BUCKET_NAME        = aws_s3_bucket.crypto_raw.id
      FOLDER_LIST_CRYPTO = "raw/list_crypto/"
    }
  }
}

# Lambda 2: Coleta os dados de mercado (Market Data)
data "archive_file" "lambda_market_zip" {
  type        = "zip"
  source_file = "lambda_market.py"
  output_path = "lambda_market.zip"
}

resource "aws_lambda_function" "ingestion_market" {
  filename      = data.archive_file.lambda_market_zip.output_path
  function_name = "crypto_market_ingestion"
  role          = aws_iam_role.lambda_role.arn
  handler       = "lambda_market.lambda_handler"
  runtime       = "python3.12"
  timeout       = 300 # 5 minutos para dar conta de todos os batches

  environment {
    variables = {
      BUCKET_NAME        = aws_s3_bucket.crypto_raw.id
      FOLDER_LIST_CRYPTO = "raw/list_crypto/" # Onde ela vai ler a lista
      FOLDER_MARKET      = "raw/market_data/" # Onde ela vai salvar os dados
    }
  }
}


# Lambda 3 Transformar os dados de mercado (Transform)

data "archive_file" "lambda_transform_zip" {
  type        = "zip"
  source_file = "lambda_transform.py"
  output_path = "lambda_transform.zip"
}

resource "aws_lambda_function" "transfomer_lambda" {
  filename = data.archive_file.lambda_transform_zip.output_path
  source_code_hash = data.archive_file.lambda_transform_zip.output_base64sha256
  function_name = "crypto_silver_transformer"
  role = aws_iam_role.iam_lambda_transformer.arn
  handler = "lambda_transform.lambda_handler"
  runtime = "python3.12"
  timeout = 120
  memory_size = 512
  layers = ["arn:aws:lambda:us-east-1:336392948345:layer:AWSSDKPandas-Python312:14"]


  environment {
    variables = {
      BUCKET_NAME = aws_s3_bucket.crypto_raw.id
      BUCKET_SILVER = aws_s3_bucket.crypto_silver.id
    }
  }
  
}