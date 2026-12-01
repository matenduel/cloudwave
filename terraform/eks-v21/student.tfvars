# 실습 노드 구성. 기본값은 서울 리전의 m5.large 두 대입니다.
node_instance_type = "m5.large"

# 공용 계정에서는 리전이 달라도 조마다 다른 이름을 씁니다. 대소문자만 달리하면 IAM 역할이 충돌합니다.
# 아래 줄 앞의 #을 지우고 실제 조 이름과 접속 대역을 적습니다.
# cluster_name        = "wave-eks-team01"
# public_access_cidrs = ["203.0.113.10/32"] # 예시 주소를 강사가 안내한 공인 IP 대역으로 교체합니다.
# owner               = "team01"
