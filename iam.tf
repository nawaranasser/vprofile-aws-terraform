resource "aws_iam_role" "tomcat" {
  name = "${var.project_name}-tomcat-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Principal = {
          Service = "ec2.amazonaws.com"
        }

        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = {
    Name = "${var.project_name}-tomcat-role"
  }
}

resource "aws_iam_role_policy_attachment" "tomcat_ssm" {
  role       = aws_iam_role.tomcat.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_role_policy" "tomcat_s3" {
  name = "${var.project_name}-tomcat-s3-read"
  role = aws_iam_role.tomcat.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Action = [
          "s3:ListBucket"
        ]

        Resource = aws_s3_bucket.artifacts.arn
      },
      {
        Effect = "Allow"

        Action = [
          "s3:GetObject"
        ]

        Resource = "${aws_s3_bucket.artifacts.arn}/*"
      }
    ]
  })
}

resource "aws_iam_instance_profile" "tomcat" {
  name = "${var.project_name}-tomcat-instance-profile"
  role = aws_iam_role.tomcat.name
}

