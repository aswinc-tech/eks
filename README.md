# EKS Cluster Setup for lrndevops.info Domain

## 🏗️ **Architecture Overview**

This EKS cluster is designed for the `lrndevops.info` domain with the following architecture:

```
Internet (lrndevops.info domain)
         ↓
    Route53 DNS
         ↓
Application Load Balancer (ALB) [Public Subnets]
         ↓
EKS Cluster [Private Subnets]
    ↓
Worker Nodes [Private Subnets]
    ↓
Applications/Pods
```

## 🎯 **EKS Cluster Placement Decision: PRIVATE SUBNETS**

### **✅ Why Private Subnets for EKS Cluster?**

1. **Security**: Worker nodes are not directly accessible from internet
2. **AWS Best Practice**: EKS control plane is managed by AWS, workers should be private
3. **Domain Access**: Public access via ALB in public subnets
4. **Cost Optimization**: VPC endpoints reduce NAT gateway costs

### **🌐 API Server Endpoint Configuration**
```hcl
cluster_endpoint_private_access = true   # Internal VPC access
cluster_endpoint_public_access  = true   # External domain access
```

**This enables:**
- **Domain connectivity**: External access via `lrndevops.info`
- **Internal access**: kubectl from within VPC
- **CI/CD integration**: External deployment pipelines can connect

## 🔄 **Load Balancer Strategy: WHY Both ALB and NLB?**

### **📊 Load Balancer Comparison**

| Feature | ALB (Application) | NLB (Network) |
|---------|------------------|---------------|
| **OSI Layer** | Layer 7 (HTTP/HTTPS) | Layer 4 (TCP/UDP) |
| **Use Case** | Web applications | High performance, TCP services |
| **SSL Termination** | ✅ Yes | ✅ Yes |
| **Path-based Routing** | ✅ Yes | ❌ No |
| **WebSocket** | ✅ Yes | ✅ Yes |
| **Performance** | Good | Excellent |
| **Cost** | Moderate | Higher |

### **🎯 When to Use Each Load Balancer**

#### **ALB (Application Load Balancer)** ✅ **PRIMARY CHOICE**
**Use For:**
- **Web applications** (React, Angular, Vue.js frontends)
- **REST APIs** (backend services)
- **Multi-tenant applications** (path-based routing)
- **SSL termination** with ACM certificates
- **Integration with lrndevops.info domain**

**Benefits:**
```yaml
# Example Kubernetes Ingress for ALB
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: lrndevops-ingress
  annotations:
    kubernetes.io/ingress.class: alb
    alb.ingress.kubernetes.io/scheme: internet-facing
    alb.ingress.kubernetes.io/target-type: ip
    alb.ingress.kubernetes.io/certificate-arn: arn:aws:acm:us-east-1:ACCOUNT:certificate/CERT-ID
spec:
  rules:
  - host: lrndevops.info
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: frontend-service
            port:
              number: 80
  - host: api.lrndevops.info
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: api-service
            port:
              number: 8080
```

#### **NLB (Network Load Balancer)** ⚡ **HIGH PERFORMANCE**
**Use For:**
- **Gaming applications** (low latency requirements)
- **Real-time applications** (WebRTC, video streaming)
- **TCP/UDP services** (databases, message queues)
- **High throughput** requirements (> 10M requests/second)

**Benefits:**
```yaml
# Example Kubernetes Service for NLB
apiVersion: v1
kind: Service
metadata:
  name: gaming-service
  annotations:
    service.beta.kubernetes.io/aws-load-balancer-type: "nlb"
    service.beta.kubernetes.io/aws-load-balancer-scheme: internet-facing
spec:
  type: LoadBalancer
  ports:
  - port: 7777
    targetPort: 7777
    protocol: TCP
  - port: 7778
    targetPort: 7778
    protocol: UDP
  selector:
    app: gaming-server
```

## 🚀 **Load Balancer Creation Strategy**

### **🎯 Recommended Approach: AWS Load Balancer Controller**

**Don't create load balancers manually in Terraform**. Instead:

1. **Install AWS Load Balancer Controller** (Kubernetes add-on)
2. **Use Kubernetes Ingress/Service** resources
3. **Load balancers created automatically** based on annotations

#### **Why This Approach?**
- ✅ **Dynamic creation**: Load balancers created per application
- ✅ **Kubernetes-native**: Managed via kubectl/Helm
- ✅ **Cost efficient**: Only create what you need
- ✅ **Auto-cleanup**: Deleted when services are removed
- ✅ **Advanced features**: Path-based routing, SSL, health checks

### **🔧 Current Terraform Configuration**
```hcl
# Load balancers NOT created in Terraform by design
create_target_groups         = false  # ✅ Correct
create_load_balancer         = false  # ✅ Correct
create_network_load_balancer = false  # ✅ Correct

# But IAM role IS created for the controller
create_load_balancer_controller_role = true  # ✅ Essential
```

## 🌐 **Domain Integration with lrndevops.info**

### **🎯 DNS Strategy**

```
lrndevops.info → ALB
├── www.lrndevops.info → Frontend App
├── api.lrndevops.info → Backend API
├── grafana.lrndevops.info → Monitoring
├── prometheus.lrndevops.info → Metrics
└── jenkins.lrndevops.info → CI/CD
```

### **📋 Implementation Steps**

#### **Step 1: Deploy EKS Cluster**
```bash
cd /home/avinsc/eks/eks
# Update vpc_id in terraform.tfvars first
terraform init
terraform plan
terraform apply
```

#### **Step 2: Install AWS Load Balancer Controller**
```bash
# Add EKS cluster to kubeconfig
aws eks update-kubeconfig --name lrndevops-dev --region us-east-1

# Install AWS Load Balancer Controller
kubectl apply -k "github.com/aws/eks-charts/stable/aws-load-balancer-controller//crds?ref=master"

# Install via Helm
helm repo add eks https://aws.github.io/eks-charts
helm install aws-load-balancer-controller eks/aws-load-balancer-controller \
  -n kube-system \
  --set clusterName=lrndevops-dev \
  --set serviceAccount.create=false \
  --set serviceAccount.name=aws-load-balancer-controller
```

#### **Step 3: Create Service Account with IRSA**
```yaml
apiVersion: v1
kind: ServiceAccount
metadata:
  name: aws-load-balancer-controller
  namespace: kube-system
  annotations:
    eks.amazonaws.com/role-arn: arn:aws:iam::ACCOUNT:role/lrndevops-dev-aws-load-balancer-controller
```

#### **Step 4: Deploy Application with Ingress**
```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: lrndevops-ingress
  annotations:
    kubernetes.io/ingress.class: alb
    alb.ingress.kubernetes.io/scheme: internet-facing
    alb.ingress.kubernetes.io/target-type: ip
    alb.ingress.kubernetes.io/ssl-redirect: '443'
    alb.ingress.kubernetes.io/certificate-arn: "arn:aws:acm:us-east-1:ACCOUNT:certificate/CERT-ID"
spec:
  rules:
  - host: lrndevops.info
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: frontend
            port:
              number: 80
```

#### **Step 5: Update Route53 DNS**
```bash
# Get ALB DNS name
kubectl get ingress lrndevops-ingress

# Create CNAME record in Route53
aws route53 change-resource-record-sets \
  --hosted-zone-id Z123456789 \
  --change-batch '{
    "Changes": [{
      "Action": "CREATE",
      "ResourceRecordSet": {
        "Name": "lrndevops.info",
        "Type": "A",
        "AliasTarget": {
          "DNSName": "ALB-DNS-NAME.elb.amazonaws.com",
          "EvaluateTargetHealth": true,
          "HostedZoneId": "ALB-ZONE-ID"
        }
      }
    }]
  }'
```

## 💰 **Cost Optimization**

### **Current Configuration Costs**
- **EKS Cluster**: $72/month (control plane)
- **Worker Nodes**: $30-200/month (depends on instance types)
- **ALB**: $16-25/month per ALB
- **NLB**: $16-25/month per NLB (if used)
- **VPC**: Included in existing VPC costs

### **💡 Cost Optimization Tips**
1. **Use Spot Instances** for worker nodes (50-90% savings)
2. **Right-size instances** based on actual usage
3. **Single ALB** with path-based routing vs multiple ALBs
4. **Enable VPC endpoints** to reduce NAT gateway costs
5. **Use Cluster Autoscaler** to scale nodes dynamically

## 🎯 **Next Steps**

1. **Update VPC ID** in [`terraform.tfvars`](eks/terraform.tfvars )
2. **Deploy EKS cluster** using Terraform
3. **Install AWS Load Balancer Controller**
4. **Deploy sample application** with Ingress
5. **Configure Route53** DNS records
6. **Add SSL certificate** from ACM
7. **Test domain connectivity**

## 🔒 **Security Considerations**

### **Network Security**
- ✅ EKS cluster in private subnets
- ✅ ALB in public subnets (internet-facing)
- ✅ Security groups restrict access
- ✅ Network ACLs provide additional layer
- ✅ VPC endpoints for private AWS communication

### **Application Security**
- 🔄 **Enable IRSA** for pod-level IAM permissions
- 🔄 **Use ACM certificates** for SSL/TLS
- 🔄 **Implement WAF** for application protection
- 🔄 **Enable GuardDuty** for threat detection
- 🔄 **Use Secrets Manager** for sensitive data

Your EKS cluster is now ready for production workloads with the `lrndevops.info` domain integration! 🚀