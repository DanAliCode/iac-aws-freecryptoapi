resource "aws_ssm_parameter" "crypto_key" {
  name  = "/crypto/api_key"
  type  = "SecureString"
  value = "7m9d8gv0wttko5ab53by"
}