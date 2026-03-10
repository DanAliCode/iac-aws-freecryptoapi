# Definir a Trust Policy (Permite que o servico Glue assuma esta Role)
resource "aws_iam_role" "glue_crawler_role" {
    name = "crypto_glue_crawler_role"

    assume_role_policy = jsonencode({
        Version = "2012-10-17"
        Statement = [
            {
                Effect = "Allow"
                Principal = {
                    Service = "glue.amazonaws.com"
                }
                Action = "sts:AssumeRole"
            }
        ]
    })
  
}

# Politica Customizada para acessar Seu Bucket S3
resource "aws_iam_policy" "glue_s3_read_policy" {
    name = "crypto_glue_s3_read_policy"
    description = "Permite que o Glue possa ler a pasta Silver e listar o bucket"

    policy = jsonencode({
        Version = "2012-10-17"
        Statement = [
            {
                Effect = "Allow"
                Action = [
                    "s3:GetObject",
                    "s3:ListBucket"
                ]
                Resource = [
                    "arn:aws:s3:::${aws_s3_bucket.crypto_raw.id}",
                    "arn:aws:s3:::${aws_s3_bucket.crypto_raw.id}/*"
                ]
            }
        ]
    })
  
}

# Anexar a politica customizada a Role
resource "aws_iam_role_policy_attachment" "glue_s3_attach" {
    role = aws_iam_role.glue_crawler_role.name
    policy_arn = aws_iam_policy.glue_s3_read_policy.arn
  
}

# Anexar a politica gerenciada da AWS para o Glue Service
resource "aws_iam_role_policy_attachment" "glue_service_attach" {
    role = aws_iam_role.glue_crawler_role.name
    policy_arn = "arn:aws:iam::aws:policy/service-role/AWSGlueServiceRole"
  
}