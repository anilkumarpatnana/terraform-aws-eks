resource "aws_eks_cluster" "roboshop" {
  name = "roboshop-eks-cluster"

  access_config {
    authentication_mode = "API"
  }

  role_arn = aws_iam_role.cluster.arn
  version  = "1.35"

  vpc_config {
    subnet_ids = [
      "subnet-0e8823b57ce38e7c4",
      "subnet-04520b776377f622b"
    ]
  }

  depends_on = [
    aws_iam_role_policy_attachment.cluster_AmazonEKSClusterPolicy,
  ]

}

resource "aws_iam_role" "cluster" {
  name = "roboshop-cluster-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = [
          "sts:AssumeRole",
          "sts:TagSession"
        ]
        Effect = "Allow"
        Principal = {
          Service = "eks.amazonaws.com"
        }
      },
    ]
  })
}
 
resource "aws_iam_role_policy_attachment" "cluster_AmazonEKSClusterPolicy" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
  role       = aws_iam_role.cluster.name
}


resource "aws_iam_role" "nodegroup" {
  name = "roboshop-nodegroup-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = [
          "sts:AssumeRole",
          "sts:TagSession"
        ]
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      },
    ]
    
  })
}


resource "aws_iam_role_policy_attachment" "worker_node" {

role = aws_iam_role.nodegroup.name
policy_arn = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"

}
resource "aws_iam_role_policy_attachment" "ecr" {

role = aws_iam_role.nodegroup.name
policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"

}

resource "aws_iam_role_policy_attachment" "cni" {

role = aws_iam_role.nodegroup.name
policy_arn = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"

}

resource "aws_iam_role_policy_attachment" "ebscsidriver" {

role = aws_iam_role.nodegroup.name
policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonEBSCSIDriverPolicy"

}

resource "aws_iam_role_policy_attachment" "efscsidriver" {

role = aws_iam_role.nodegroup.name
policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonEFSCSIDriverPolicy"

}





resource "aws_launch_template" "node_group_1" {
  name_prefix = "roboshop-node-group-1-instance"

  metadata_options {
  http_endpoint               = "enabled"
  http_tokens                 = "required"
  http_put_response_hop_limit = 2
}

tag_specifications {
    resource_type = "instance"
    tags = {
      Name = "roboshop-eks-worker-node"
    }
  }
  
}
resource "aws_eks_node_group" "node_group_1" {
  cluster_name    = aws_eks_cluster.roboshop.name
  node_group_name = "group-1"
  node_role_arn   = aws_iam_role.nodegroup.arn
  subnet_ids      = ["subnet-0e8823b57ce38e7c4","subnet-04520b776377f622b"]
  capacity_type = "SPOT"
  instance_types = [ "m5.large", "m5a.large", "c5.large", "c5a.large", "r5.large"] 
  launch_template {
  id = aws_launch_template.node_group_1.id
  version = aws_launch_template.node_group_1.latest_version
  }

  

scaling_config {
    desired_size = 2
    max_size     = 2
    min_size     = 1
  }
  
  depends_on = [

    aws_iam_role.nodegroup,
    aws_iam_role_policy_attachment.worker_node,
    aws_iam_role_policy_attachment.ecr,
    aws_iam_role_policy_attachment.cni
  ]

  tags = {
    Name = "node-group-1"
  }
}


# 1. Register your workstation IAM role with the EKS cluster
resource "aws_eks_access_entry" "workstation" {
  cluster_name  = aws_eks_cluster.roboshop.name
  principal_arn = aws_iam_role.main.arn
  type          = "STANDARD"
}

# 2. Attach the cluster-admin EKS access policy to that entry
resource "aws_eks_access_policy_association" "workstation_admin" {
  cluster_name  = aws_eks_cluster.roboshop.name
  principal_arn = aws_eks_access_entry.workstation.principal_arn
  policy_arn    = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"

  access_scope {
    type = "cluster"
  }
}


# Mteric server for k8s
resource "aws_eks_addon" "metrics_server" {
  cluster_name = aws_eks_cluster.roboshop.name
  addon_name   = "metrics-server"

  depends_on = [
    aws_eks_node_group.node_group_1
  ]
}

