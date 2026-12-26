resource "terraform_data" "workstation_bootstrap" {

triggers_replace = [module.workstation.instance_id]

provisioner "file" {

    source = "workstation-bootstrap.sh"
    destination = "/tmp/workstation-bootstrap.sh"
  
}

connection {
  host = module.workstation.public_ip
  user = "ec2-user"
  password = "DevOps321"
  type = "ssh"
}

provisioner "remote-exec" {
  inline = [
    "sed -i 's/\\r$//' /tmp/workstation-bootstrap.sh",
    "chmod +x /tmp/workstation-bootstrap.sh",
    "sudo bash /tmp/workstation-bootstrap.sh"
  ]
}  
}