module "workstation" {

    source = "git::https://github.com/anilkumarpatnana/terraform-ec2-module.git?ref=main"


    project = "roboshop"
    environment = "dev"
    ami_id = "ami-0055977a6e828a4f4"
    instance_name = "eks-workstation"
    instance_type = "t3.small"
    vpc_security_group_ids = ["sg-0e77a8046e6232e79"]
    subnet_ids = ["subnet-04520b776377f622b"]
    iam_instance_profile = aws_iam_instance_profile.main.name
    ec2_tags = {
        Name = "eks-workstation"
    }

}

resource "aws_iam_policy" "main" {
  name        = "workstation-policy"

  policy = jsonencode({
    "Version": "2012-10-17",
    "Statement": [
        {
            "Effect": "Allow",
            "Action": "*",
            "Resource": "*"
        }
    ]
})
}

resource "aws_iam_role" "main" {
  name = "workstation-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Sid    = ""
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      },
    ]
  })
}



resource "aws_iam_role_policy_attachment" "main" {
  role       = aws_iam_role.main.name
  policy_arn = aws_iam_policy.main.arn
}

resource "aws_iam_instance_profile" "main" {
  name = "workstation-profile"
  role = aws_iam_role.main.name
}

