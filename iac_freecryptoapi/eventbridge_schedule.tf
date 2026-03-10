# 1. Criar o agendamento no novo EventBridge Scheduler
resource "aws_scheduler_schedule" "daily_ingestion_new" {
  name = "daily-crypto-ingestion-scheduler"

  flexible_time_window {
    mode = "OFF"
  }

  # 11:00 UTC = 08:00 Brasília
  schedule_expression = "cron(0 11 * * ? *)"

  target {
    arn      = aws_lambda_function.ingestion_market.arn
    role_arn = aws_iam_role.scheduler_role.arn # Precisamos de uma role para o Scheduler
  }
}

# 2. Role para o Scheduler poder chamar a Lambda
resource "aws_iam_role" "scheduler_role" {
  name = "crypto_scheduler_role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = { Service = "scheduler.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy" "scheduler_lambda_invoke" {
  name = "scheduler_lambda_invoke"
  role = aws_iam_role.scheduler_role.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action   = "lambda:InvokeFunction"
      Effect   = "Allow"
      Resource = aws_lambda_function.ingestion_market.arn
    }]
  })
}