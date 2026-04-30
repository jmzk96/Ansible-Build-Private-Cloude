<!-- omit in toc -->
# Automated Setup of Cloudera Big Data Plattform
<!-- omit in toc -->
# Table of Contents

- [1 Project Description](#1-project-description)
- [2 Project Accessability](#2-project-accessability)
- [3 Project Usage](#3-project-usage)
	- [3.1 Create cluster using the setup.sh script](#31-create-cluster-using-the-setupsh-script)
		- [3.1.1 Create config file for cluster](#311-create-config-file-for-cluster)
		- [3.1.2 Execute setup.sh script](#312-execute-setupsh-script)
		- [3.1.3 Monitor the logs](#313-monitor-the-logs)
	- [3.2 Manually create cluster using ansible-playbook command](#32-manually-create-cluster-using-ansible-playbook-command)
		- [3.2.1 Create new ansible inventory](#321-create-new-ansible-inventory)
		- [3.2.2 Use existing ansible inventory](#322-use-existing-ansible-inventory)
		- [3.2.3 Execute ansible playbooks](#323-execute-ansible-playbooks)
- [4 Access Cloudera Cluster](#4-access-cloudera-cluster)
- [5 Further Information](#5-further-information)
	- [5.1 Cluster config files](#51-cluster-config-files)
	- [5.2 Output from the setup.sh script](#52-output-from-the-setupsh-script)
- [6 Contributing to the Project](#6-contributing-to-the-project)
	- [6.1 Remember to encode your files UTF-8. Nothing else.](#61-remember-to-encode-your-files-utf-8-nothing-else)
	- [6.2 Configure line-endings](#62-configure-line-endings)
- [7. Further Information](#7-further-information)
	- [7.1 Setup a Kerberos](#71-setup-a-kerberos)
	- [7.2 Test a role](#72-test-a-role)
	- [7.3 Documentation](#73-documentation)
	- [7.4 Export Cluster Template](#74-export-cluster-template)


# 1 Project Description
This project is specificially designed for the Open Telekom Cloud


This Project gives the option of creating a singlenode Cluster or using a multinode Cluster with 5 nodes.

This project is designed to be executed from the Bigdata-Utility Server in the Open Telekom Cloud.

# 2 Project Accessability


The `Bigdata-Utility Server` can be accessed via SSH under: 
- **192.168.130.250**
- Make sure to use the bigdata-private.ppk when connecting.
- If a new user is required please look in the documentation for how to create a new user. 



Clone the project in your home directory:

```
$ cd ~
$ git clone 
$ cd cloudera-local
```

# 3 Project Usage

## 3.1 Create cluster using the setup.sh script

### 3.1.1 Create config file for cluster
```
$ cp cluster.conf.sample <my-cluster.conf>
$ vi <my-cluster.conf>
$ machine1=<insert cluster node ip here>
$ machine1_fqdn=<insert cluster node fqdn here>
$ ...
$ machine5=<insert cluster node ip here>
$ machine5_fqdn=<insert cluster node fqdn here>
$ local=<my-local-setup>
```
### 3.1.2 Execute setup.sh script
```
$ ./setup.sh <my-cluster1.conf> <my-cluster2.conf>
```
### 3.1.3 Monitor the logs
```
$ cd ~
$ tail -f cloudera-local/log/<my-cluster.log>
```
## 3.2 Manually create cluster using ansible-playbook command

### 3.2.1 Create new ansible inventory

`Disclaimer:`
- This requires a lot of careful manual actions
- This requires the specified hosts to be present in /etc/hosts
- All placeholders <> need to be replaced by the desired values
```
$ cd cloudera-local
$ cp ansible/inventories/singlenode.yml <my-inventory.yml>
$ cp ansible/inventories/multinode5.yml <my-inventory.yml>
$ vi <my-inventory.yml>
``` 
### 3.2.2 Use existing ansible inventory
`Disclaimer:`
- This is only possible after previous execution of `setup.sh` script
- Carefully check if the inventory resembles the desired cluster setup
```
$ cd cloudera-local
$ cp custom_inventories/<my-inventory.yml> <my-inventory.yml>
$ vi <my-inventory.yml>
``` 
### 3.2.3 Execute ansible playbooks
`Disclaimer:`
- hadoop-administration-local.yml -> Hadoop Administration
- hadoop-basis-local.yml -> Hadoop Grundlagen
- spark-local -> Spark local
- common-roles -> Stage 1
- cloudera-manager -> Stage 2
- cloudera-cluster -> Stage 3

```
$ cd cloudera-local
$ ansible-playbook -i ansible/inventories/common.yml -i <my-inventory.yml> <playbook.yml>
```

# 4 Access Cloudera Cluster

- Connect to Cloudera Manager Web UI:
```
http://<machine1>:7180
User: admin
Password: admin
```

# 5 Further Information

## 5.1 Cluster config files

+ **local**=basis will create a singlenode cluster
+ **local**=spark will create a singlenode cluster
+ **local**=administration will create a multinode cluster
+ **local**=nosql will create a singlenode cluster
+ **setup**=singlenode/multinode can be set seperately but have no effect when local is set
+ **deployment_stage**=1/2/3 can be set sepereately but has no effect when local is set
    
## 5.2 Output from the setup.sh script
+ The `setup.sh` script will create a `cluster_inventory.yml` file under `custom_inventories/<my-cluster_inventory.yml`
+ This `<my-cluster_inventory.yml>` file is used as ansible inventory for executing the ansible script
+ The Ansible Log is available under `cloudera-local/log/<my-cluster.log>`
+ Both log and inventory inherit their name from the `<my-cluster.conf>` file

# 6 Contributing to the Project
	
## 6.1 Remember to encode your files UTF-8. Nothing else.
- Don't ever use Windows Editor. ASCII is okay - ASCII is a subset of UTF-8.
	```
	file <my-file1> <my-file2>
	<my-file1>: ASCII text
	<my-file2>: UTF-8 Unicode text
	```
## 6.2 Configure line-endings

- Keep in mind to set line-endings to *LF* (and *not* CRLF/Windows-style)
	```
	$ git config --global core.autocrlf false
	$ git config --global --get core.autocrlf
	false
	```
- How to fix line-endings:
	```
	$ file datei.txt
	datei.txt: ASCII text, with CRLF line terminators
	$ dos2unix datei.txt
	dos2unix: datei.txt MODE 0100644  (regular file)
	dos2unix: using ./d2utmp6LB2Sh as temporary file
	dos2unix: converting file datei.txt to Unix format...
	$ file datei.txt
	datei.txt: ASCII text
	$ git add datei.txt
	```

# 7. Further Information

## 7.1 Setup a Kerberos 

This will not kerberize the Hadoop Cluster itself! Only Kerberos in installed and Linux users, Linux groups  and Kerberos principals are created.  

	ansible-playbook -i inventories/defaults.yml -i inventories/singlenode.yml setup-kerberos.yml


## 7.2 Test a role

To test a role, the top level playbook `test-role.yml` can be used. Add the role name to the playbook and start execution of the role withh the following command:
```
$ cd ~
$ cd cloudera-local/ansible/cloudera
$ ansible-playbook -i inventories/singlenode.yml test-role.yml
```
## 7.3 Documentation

The more detailed documentation for this project can be found under the doku/ folder.



## 7.4 Export Cluster Template

The Cloudera Manager API has to be used, to export a cluster template. The following command can be used to export the current configuration of `cluster-1`:

```
curl -u admin:admin "http://localhost:7180/api/v32/clusters/cluster-1/export" cluster-1-template.json
```

To use the template with Ansible, some fixed values have to be replaced by variables.

It's recommended, to update the existing one instead of replacing it. The templates are located here:

`ansible/cloudera/roles/cloudera-cluster/templates`

