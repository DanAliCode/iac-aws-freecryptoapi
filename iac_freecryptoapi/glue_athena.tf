# Criando o Banco de Dados no Glue (que aparece no Athena)
resource "aws_glue_catalog_database" "crypto_db" {
  name = "crypto_analytics_db"
}

# Criar o Crawler para escanear a Silver
resource "aws_glue_crawler" "silver_crawler" {
    database_name = aws_glue_catalog_database.crypto_db.name
    name = "crypto_silver_crawler"
    role = aws_iam_role.glue_crawler_role.arn

    s3_target {
      path = "s3://${aws_s3_bucket.crypto_raw.id}/silver/market_data/"
    }

    # Configurando para rodar sob demanda (ou por schedule)
    configuration = jsonencode({
        Version = 1.0
        CrawlerOutput = {
            Partitions = {
                AddOrUpdateBehavior = "InheritFromTable"
            }
        }
    })
  
}

# Criar o Workgroup do Athena com o caminho do S3 configurado
resource "aws_athena_workgroup" "crypto_workgroup" {
    name = "crypto_analytics_workgroup"

    configuration {
      enforce_workgroup_configuration = true
      publish_cloudwatch_metrics_enabled = true

      result_configuration {
        output_location = "s3://${aws_s3_bucket.crypto_raw.id}/athena-results/"
      }
    }
  
  # Forca a atualizacao se o workgroup ja existir (para atualizar o output_location, por exemplo)
  force_destroy = true
}
