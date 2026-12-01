# 수업용 S3 버킷과 권한 비교. 목록 조회는 기본 Pod에서 성공하고 demo/restricted에서는 거부됩니다.
data "aws_caller_identity" "current" {}

locals {
  # 같은 계정에서 여러 클러스터를 운영하면 각자의 버킷을 사용합니다.
  # 서울의 기본 실습 이름에는 이전 수업 버킷 이름을 유지합니다.
  demo_bucket_base   = "cloudwave-perm-demo-${data.aws_caller_identity.current.account_id}"
  demo_bucket_suffix = substr(sha256("${var.region}/${var.cluster_name}"), 0, 12)
  demo_bucket_name   = var.cluster_name == "wave-eks" && var.region == "ap-northeast-2" ? local.demo_bucket_base : "${local.demo_bucket_base}-${local.demo_bucket_suffix}"
}

resource "aws_s3_bucket" "perm_demo" {
  bucket        = local.demo_bucket_name
  force_destroy = true # 이 버킷의 실습 객체는 destroy 때 함께 삭제됩니다.
}

resource "aws_s3_object" "perm_demo_readme" {
  bucket  = aws_s3_bucket.perm_demo.id
  key     = "hello-from-instructor.txt"
  content = "CloudWave S3 permissions lab.\n"
}

output "demo_bucket_name" {
  description = "수업용 S3 목록 조회에 사용할 버킷 이름"
  value       = aws_s3_bucket.perm_demo.id
}

# 노드 역할은 이 실습 버킷의 목록과 제공한 파일 한 개만 읽습니다.
resource "aws_iam_role_policy" "node_s3_read" {
  name = "read-classroom-bucket"
  role = module.eks.eks_managed_node_groups["default"].iam_role_name
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "s3:ListBucket"
        Resource = aws_s3_bucket.perm_demo.arn
      },
      {
        Effect   = "Allow"
        Action   = "s3:GetObject"
        Resource = "${aws_s3_bucket.perm_demo.arn}/${aws_s3_object.perm_demo_readme.key}"
      }
    ]
  })
}

# 2막의 "거부"를 만드는 쪽: 권한 정책을 하나도 붙이지 않은 역할입니다. IAM은 명시적으로
# 허용하지 않은 요청을 전부 거부하므로(암묵적 거부), 빈 역할이 곧 "S3 권한이 없는 역할"입니다.
# 신뢰 정책은 EBS CSI(002)·LBC(003)와 같은 Pod Identity 표준형입니다: EKS의 Pod Identity
# 서비스(pods.eks.amazonaws.com)만 이 역할을 쓸 수 있고, sts:TagSession은 EKS가 "어느
# 클러스터의 어느 파드인지"를 세션 태그로 남기는 데 필요해 AssumeRole과 함께 허용합니다.
resource "aws_iam_role" "s3_demo_restricted" {
  name = "${var.cluster_name}-s3-demo-restricted"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "pods.eks.amazonaws.com"
        }
        Action = [
          "sts:AssumeRole",
          "sts:TagSession"
        ]
      }
    ]
  })
}

# "demo 네임스페이스의 restricted 서비스어카운트로 뜨는 파드는 위의 빈 역할을 쓴다"는 매핑.
# Pod Identity는 노드 역할에 권한을 더하는 게 아니라 자리를 통째로 바꿔 끼우므로, 이 매핑이
# 걸린 파드는 노드 역할에 부여한 실습 버킷 조회 권한을 받지 않습니다 — 그것이 2막의 AccessDenied입니다.
# 네임스페이스·서비스어카운트 이름은 체험 문서의 파드 스펙과 맞춘 값입니다. 매핑은 이름
# 기준이라 서비스어카운트가 아직 없어도 만들 수 있고(003의 LBC와 같은 성질), 나중에 강사가
# kubectl로 같은 이름의 서비스어카운트를 만들면 그때부터 권한이 붙습니다.
resource "aws_eks_pod_identity_association" "s3_demo_restricted" {
  cluster_name    = module.eks.cluster_name
  namespace       = "demo"
  service_account = "restricted"
  role_arn        = aws_iam_role.s3_demo_restricted.arn
}
