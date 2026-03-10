resource "aws_iam_role" "lambda_role" {
  name = "crypto_ingestion_role"

  # Terraform's "jsonencode" function converts a
  # Terraform expression result to valid JSON syntax.
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Sid    = ""
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      },
    ]
  })

  tags = {
    tag-key = "lambda-ingestion"
  }
}

resource "aws_iam_policy" "lambda_s3_ssm_policy" {
  name        = "crypto_lambda_policy"
  description = "Permite acesso ao S3 e SSM"

  # Terraform's "jsonencode" function converts a
  # Terraform expression result to valid JSON syntax.
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = [
          "s3:PutObject",
          "s3:GetObject",
          "s3:DeleteObject",
          "s3:ListBucket"
        ]
        Effect   = "Allow"
        Resource = "${aws_s3_bucket.crypto_raw.arn}/*"
      },
      {
        # Permissão para ler a chave da API no SSM
        Action = [
          "ssm:GetParameter"
        ]
        Effect = "Allow"
        Resource = aws_ssm_parameter.crypto_key.arn
      }
    ]
  })
}


resource "aws_iam_role_policy_attachment" "crypto-attach" {
  role       = aws_iam_role.lambda_role.name
  policy_arn = aws_iam_policy.lambda_s3_ssm_policy.arn
}


# Role para a Lambda de transformacao (Silver)
resource "aws_iam_role" "iam_lambda_transformer" {
  name = "crypto_transformer_lambda_role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      },
    ]
  })   
}

# Politica de acesso ao S3 e Logs
resource "aws_iam_role_policy" "policy_lambda_transformer" {
  name = "crypto_transfomer_policy"
  role = aws_iam_role.iam_lambda_transformer.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = [
          "s3:PutObject",
          "s3:GetObject",
          "s3:ListBucket",
          "s3:DeleteObject"
        ]
        Effect   = "Allow"
        Resource = [
          "${aws_s3_bucket.crypto_raw.arn}",
          "${aws_s3_bucket.crypto_raw.arn}/*"
          ]
      },
      {
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Effect   = "Allow"
        Resource = "arn:aws:logs:*:*:*"
      }
    ]
  })
}







# Role para o Step Functions conseguir chamar Lambdas
resource "aws_iam_role" "step_functions_role" {
  name = "crypto_step_functions_role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Sid    = ""
        Principal = {
          Service = "states.amazonaws.com"
        }
      },
    ]
  })
  
}

# Politica para o Step Functions invoccar Lambdas
resource "aws_iam_role_policy" "step_functions_policy" {
  name = "crypto_step_functions_policy"
  role = aws_iam_role.step_functions_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = [
          "lambda:InvokeFunction"
        ]
        Effect   = "Allow"
        Resource = "*"
      }
    ]
  })
  
}

# Role para o EventBridge conseguir disparar o Step Functions
resource "aws_iam_role" "eventbridge_role" {
  name = "crypto_eventbridge_role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Sid    = ""
        Principal = {
          Service = "events.amazonaws.com"
        }
      },
    ]
  })
  
}

resource "aws_iam_role_policy" "eventbridge_policy" {
  name = "crypto_eventbridge_policy"
  role = aws_iam_role.eventbridge_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = [
          "states:StartExecution"
        ]
        Effect   = "Allow"
        Resource = aws_sfn_state_machine.crypto_pipeline.arn
      }
    ]
  })
  
}


# Role para o Glue Crawler
resource "aws_iam_policy" "step_functions_glue_policy" {
  name = "StepFunctionsGluePolicy"
  description = "Permite que o Step Functions inicie o Glue Crawler"
  
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = [
          "glue:StartCrawler",
          "glue:GetCrawler"
        ]
        Effect   = "Allow"
        Resource = "arn:aws:glue:us-east-1:716543269656:crawler/crypto_silver_crawler"
      }
    ]
  })
  
}

# Anexa essa politica a Role que o Step Functions usa
resource "aws_iam_role_policy_attachment" "sfn_glue_attach" {
  role = aws_iam_role.step_functions_role.name
  policy_arn = aws_iam_policy.step_functions_glue_policy.arn
  
}