resource "aws_ecr_repository" "repo" {
  name = "${var.project_name}-demo"
  image_scanning_configuration { scan_on_push = true }
  tags = { Name = "${var.project_name}-ecr" }
}
