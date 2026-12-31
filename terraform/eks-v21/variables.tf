#########################################################################################################
## 실습 중 바꿀 수 있는 값만 변수로 뺐습니다.
#########################################################################################################

variable "region" {
  description = "자원을 만들 AWS 리전"
  type        = string
  default     = "ap-northeast-2"
}

variable "cluster_name" {
  description = "EKS 클러스터 이름. VPC 등 부속 자원 이름의 접두어로도 쓰입니다"
  type        = string
  default     = "wave-eks"

  # IAM 역할 이름은 64자까지입니다. EKS 모듈의 "-cluster-"(9자)와
  # AWS 공급자의 고유 접미사(26자)를 제외하면 클러스터 이름에 29자를 쓸 수 있습니다.
  validation {
    condition     = can(regex("^[A-Za-z0-9][A-Za-z0-9_-]{0,28}$", var.cluster_name))
    error_message = "cluster_name은 영문·숫자로 시작하는 1~29자로 적습니다. 이후에는 영문, 숫자, 밑줄(_), 하이픈(-)을 쓸 수 있습니다."
  }
  validation {
    condition     = !can(regex("^sg(-|$)", var.cluster_name))
    error_message = "cluster_name이 sg 또는 sg-로 시작하는 이름이면 보안 그룹 이름이 EC2의 예약 접두어 sg-로 시작합니다. 다른 이름을 적습니다."
  }
}

variable "kubernetes_version" {
  description = "EKS 쿠버네티스 버전"
  type        = string
  default     = "1.37"
}

variable "node_instance_type" {
  description = "노드 인스턴스 타입"
  type        = string
  # Kafka 등 여러 워크로드를 함께 배치하는 수업의 기본값입니다.
  default = "m6i.large"
}

variable "node_count" {
  description = "노드 개수"
  type        = number
  default     = 2

  validation {
    condition     = try(var.node_count >= 1 && floor(var.node_count) == var.node_count, false)
    error_message = "node_count는 1 이상의 정수입니다. 수업용 애드온을 실행할 워커 노드가 필요합니다."
  }
}

variable "owner" {
  description = "자원 소유자 태그 값. 본인 이름이나 ID로 바꾸면 콘솔에서 자기 자원을 찾기 쉽습니다"
  type        = string
  default     = "cloudwave-student"

  validation {
    condition     = can(regex("^[\\p{L}\\p{Z}\\p{N}_.:/=+@-]{1,256}$", var.owner)) && try(trimspace(var.owner) != "", false)
    error_message = "owner에는 실습 소유자 이름이나 ID를 1~256자로 적습니다. 한글 등 문자, 숫자, 공백, _ . : / = + - @ 를 쓸 수 있으며 공백만 입력할 수는 없습니다."
  }
}

variable "public_access_cidrs" {
  description = "EKS API 퍼블릭 엔드포인트 접근을 허용할 CIDR 목록. 내 IP /32로 좁히기를 권장합니다"
  type        = list(string)
  default     = ["0.0.0.0/0"]

  # 이 구성의 클러스터는 IPv4를 사용합니다. /32는 호스트 한 대, /24 등은 네트워크 주소로 적습니다.
  validation {
    condition = try(length(var.public_access_cidrs) > 0 && alltrue([
      for cidr in var.public_access_cidrs : try(cidrnetmask(cidr) != "" && cidrsubnet(cidr, 0, 0) == cidr, false)
    ]), false)
    error_message = "public_access_cidrs에는 IPv4 CIDR을 하나 이상 적습니다. 한 주소는 203.0.113.10/32, 대역은 203.0.113.0/24처럼 네트워크의 시작 주소로 적습니다."
  }
}
