# Regra que filtra apenas arquivos criados na pasta raw/
resource "aws_cloudwatch_event_rule" "s3_event_rule" {
  name = "capture-s3-crypto-upload"
  description = " Dispara Step Function quando arquivo cai no S3"

  event_pattern = jsonencode({
    source = ["aws.s3"]
    detail-type = ["Object Created"]
    detail = {
      bucket = {
        name = [aws_s3_bucket.crypto_raw.id]
  }
      object = {
        key = [
          { prefix = "raw/market_data/" }
          # { prefix = "raw/list_crypto/" }
        ]
      }
    }
  })
}

# Definir o alvo (Target) da regra: o Step functions
resource "aws_cloudwatch_event_target" "step_function_target" {
  rule = aws_cloudwatch_event_rule.s3_event_rule.name
  arn = aws_sfn_state_machine.crypto_pipeline.arn
  role_arn = aws_iam_role.eventbridge_role.arn
}