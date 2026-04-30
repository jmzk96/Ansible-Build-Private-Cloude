#!/bin/bash
#################
# Global Variables
#################
ORIGIN_INVENTORY_PATH=ansible/inventories
CUSTOM_INVENTORY_PATH=custom_inventories
LOG_FILE_PATH=log
CDH6_FULL_VERSION=6.3.2
CDH7_FULL_VERSION=7.1.7.0
CM6_FULL_VERSION=6.3.1
CM7_FULL_VERSION=7.5.5
CDH6_PARCEL_FILENAME=6.3.2-1.cdh6.3.2.p0.1605554
CDH7_PARCEL_FILENAME=7.1.7-1.cdh7.1.7.p0.15945976
LOG_FILE_ARRAY=()
CONFIG_FILE_ARRAY=()
INVENTORY_FILE_ARRAY=()
LINE=$(printf '%*s\n' "${COLUMNS:-$(tput cols)}" '' | tr ' ' -)

# Print Line for readability
echo ${LINE}

############################################
# Check for correct script usage
# Checks if one or more config files
# have been parsed as arguments to the script
#############################################
if [ ${#} -eq 0 ]
then
  printf "Error: Missing cluster config file.\nUsage: ./setup.sh cluster1.conf cluster2.conf ...\n"
  exit 1
fi

#########################################
# Read config file into CONFIG_FILE_ARRAY
# Checks if the given files exist
#########################################
while [ ${#} -gt 0 ]
do
  if [ ! -f ${1} ]
  then
    printf "Error: ${1} file not found.\nCreate: ${1}\n"
    exit 1
  fi
  CONFIG_FILE_ARRAY+=(${1})
  shift
done

#############################################################
# Create CUSTOM_INVENTORY_PATH directory if it does not exist
#############################################################
printf "Creating ${CUSTOM_INVENTORY_PATH}\n"
mkdir -p ${CUSTOM_INVENTORY_PATH}

############################################
# Create LOG_FILE_PATH if it does not exist
############################################
printf "Creating ${LOG_FILE_PATH}\n"
mkdir -p ${LOG_FILE_PATH}

############################################################
# Method to get property values from cluster properties file
############################################################
function getProperty {
  PROP_KEY=${1}
  CONFIG_FILE_KEY=${2}
  PROP_VALUE=$(cat ${CONFIG_FILE_KEY} | grep -v ^\# | grep "${PROP_KEY}=" | cut -d'=' -f2)
  echo ${PROP_VALUE}
}

##########################################
# Method to get last changed date from file
##########################################
function getDate {
  FILE_KEY=${1}
  DATE_VALUE=$(date -r $FILE_KEY "+%d-%m-%Y-%H-%M-%S")
  echo ${DATE_VALUE}
}

#############################################
# Function to get array index of PID value
#############################################
function getIndex {
    ARRAY=("${@}")
    VALUE=${PID}
    for INDEX in ${!ARRAY[@]}
    do
      if [[ ${ARRAY[$INDEX]} -eq ${VALUE} ]]
      then
        echo ${INDEX}
      fi
    done
}

###############
# Starting setup
###############
printf "Starting OTC setup...\n"
echo ${LINE} | tee -a ${LOG_FILE}

########################################################################################
# Looping over the CONFIG_FILE_ARRAY
# Creates Log files and inventory files
# INVENTORY_FILE will be the name including the path of the newly generated Inventory File
# INVENTORY_FILE_NAME is only a support variable to generate the Inventory File
# LOG_FILE will be the name of the log file to log the ansible output
#########################################################################################
for CONFIG_FILE in ${CONFIG_FILE_ARRAY[@]}
do
  #Echo the current config file
  printf "Validating ${CONFIG_FILE}\n"
  #Get Properties and define Variables
  ANSIBLE_USER=$(getProperty "ansible_user" "${CONFIG_FILE}")
  SETUP=$(getProperty "setup" "${CONFIG_FILE}")
  DATABASE_HOST_FQDN=$(getProperty "machine1_fqdn" "${CONFIG_FILE}")
  PROXY_REQUIRED=$(getProperty "proxy_required" "${CONFIG_FILE}")
  IP_ARRAY=($(getProperty "machine1" "${CONFIG_FILE}") $(getProperty "machine2" "${CONFIG_FILE}") $(getProperty "machine3" "${CONFIG_FILE}") $(getProperty "machine4" "${CONFIG_FILE}") $(getProperty "machine5" "${CONFIG_FILE}"))
  FQDN_ARRAY=($(getProperty "machine1_fqdn" "${CONFIG_FILE}") $(getProperty "machine2_fqdn" "${CONFIG_FILE}") $(getProperty "machine3_fqdn" "${CONFIG_FILE}") $(getProperty "machine4_fqdn" "${CONFIG_FILE}") $(getProperty "machine5_fqdn" "${CONFIG_FILE}"))
  FILE_NAME=$(echo ${CONFIG_FILE} | cut -f1 -d .)
  INVENTORY_FILE=$CUSTOM_INVENTORY_PATH/${FILE_NAME}_inventory.yml
  LOG_FILE=$LOG_FILE_PATH/${FILE_NAME}.log
  DEPLOYMENT_STAGE=$(getProperty "deployment_stage" "${CONFIG_FILE}")
  local=$(getProperty "local" "${CONFIG_FILE}")
  CDH_MAJOR_VERSION=$(getProperty "cdh_major_version" "${CONFIG_FILE}")
  #Append current INVENTORY_FILE to INVENTORY_FILE_ARRAY
  INVENTORY_FILE_ARRAY+=(${INVENTORY_FILE})
  #Append current LOG_FILE to LOG_FILE_ARRAY
  LOG_FILE_ARRAY+=(${LOG_FILE})

  #Check if LOG_FILE already exists and if so rename file
  if [ -f "${LOG_FILE}" ]
  then
    OLD_LOG_FILE=${LOG_FILE}_$(getDate "${LOG_FILE}")_old.log
    mv ${LOG_FILE} ${OLD_LOG_FILE}
  fi

  #Check if INVENTORY_FILE already exists and if so rename file
  if [ -f "${INVENTORY_FILE}" ]
  then
    OLD_INVENTORY=${INVENTORY_FILE}_$(getDate "${INVENTORY_FILE}")_old.yml
    mv ${INVENTORY_FILE} ${OLD_INVENTORY}
    printf "Found old cluster_inventory.yml...\n" >> ${LOG_FILE}
    printf "Moved to ${OLD_INVENTORY}...\n" >> ${LOG_FILE}
  fi

  ############################################################
  # Validating the config file
  # Set variables according to local setup
  # Determine wether to use singlenode or multinode setup
  # Checks if inventory file exists
  ############################################################
  if [ ! -z "${local}" ] 
  then
    DEPLOYMENT_ARRAY+=(${local})
    if [ "${local}" != "basis" ] && [ "${local}" != "administration" ] && [ "${local}" != "administration_stage3" ] && [ "${local}" != "spark" ] && [ "${local}" != "nosql" ] && [ "${local}" != "ml" ]
    then
      printf "local needs to be basis, administration, administration_stage3, spark, nosql or ml found: ${local} \nAborting cluster deployment...\n" | tee -a ${LOG_FILE}
      exit
    fi
    if [ "${local}" != "nosql" ] && [ "${local}" != "ml" ] && [ "${CDH_MAJOR_VERSION}" != "6" ] && [ "${CDH_MAJOR_VERSION}" != "7" ] && [ "${CDH_MAJOR_VERSION}" != "" ]
    then
      printf "cdh_major_version needs to be set to 6 or 7. \nAborting cluster deployment...\n" | tee -a ${LOG_FILE}
      exit
    elif [ "${CDH_MAJOR_VERSION}" = "" ]
    then
      "${CDH_MAJOR_VERSION}" = "6"
      printf "Die CDH-Version wurde per default auf 6 gesetzt\n"
    fi
    if [ "${local}" = "basis" ] || [ "${local}" = "spark" ] || [ "${local}" = "nosql" ] || [ "${local}" = "ml" ]
    then
      SETUP=singlenode
      if [ ! -f ${ORIGIN_INVENTORY_PATH}/singlenode.yml ]
      then
        printf "Required inventory file singlenode.yml not found, aborting script execution...\n" | tee -a ${LOG_FILE}
        exit
      fi
      if [ "${#IP_ARRAY[@]}" != 1 ] || [ "${#FQDN_ARRAY[@]}" != 1 ]
      then
        printf "Number of ip addresses and hostnames in ${CONFIG_FILE} need to be 1, aborting script execution...\n" | tee -a ${LOG_FILE}
        exit
      fi
      printf "Using singlenode template...\n" | tee -a ${LOG_FILE}
      cp ${ORIGIN_INVENTORY_PATH}/singlenode.yml ${INVENTORY_FILE}	
    elif [ "${local}" = "administration" ] || [ "${local}" = "administration_stage3" ]
    then
      SETUP=multinode
      if [ ! -f ${ORIGIN_INVENTORY_PATH}/multinode5.yml ]
      then
        printf "Required inventory file multinode5.yml not found, aborting script execution...\n" | tee -a ${LOG_FILE}
        exit
      fi
      if [ "${#IP_ARRAY[@]}" != 5 ] || [ "${#FQDN_ARRAY[@]}" != 5 ]
      then
        printf "Number of ip addresses and hostnames in ${CONFIG_FILE} need to be 5, aborting script execution...\n" | tee -a ${LOG_FILE}
        exit
      fi
      printf "Using multinode template...\n" | tee -a ${LOG_FILE}
      cp ${ORIGIN_INVENTORY_PATH}/multinode5.yml ${INVENTORY_FILE}
    fi
  fi

  if [ -z "${local}" ]
  then
    DEPLOYMENT_ARRAY+=(${DEPLOYMENT_STAGE})
    if [ "${SETUP}" != "singlenode" ] && [ "${SETUP}" != "multinode" ]
    then
      printf "Setup needs to be 'singlenode' or 'multinode', found: ${SETUP} \nAborting script execution.." | tee -a ${LOG_FILE}
      exit
    elif [ "${CDH_MAJOR_VERSION}" != "6" ] && [ "${CDH_MAJOR_VERSION}" != "7" ] && [ "${CDH_MAJOR_VERSION}" != "" ]
    then
      printf "cdh_major_version needs to be set to 6 or 7. \nAborting cluster deployment...\n" | tee -a ${LOG_FILE}
      exit
    elif [ "${CDH_MAJOR_VERSION}" = "" ]
    then
      "${CDH_MAJOR_VERSION}" = "6"
      printf "Die CDH-Version wurde per default auf 6 gesetzt\n"
    elif [ "${DEPLOYMENT_STAGE}" != "1" ] && [ "${DEPLOYMENT_STAGE}" != "2" ] && [ "${DEPLOYMENT_STAGE}" != "3" ]
    then
      printf "Deployment Stage needs to be 1,2 or 3, found ${DEPLOYMENT_STAGE} \nAborting cluster deployment...\n" | tee -a ${LOG_FILE}
      exit
    fi
    if [ "${SETUP}" = "multinode" ]
    then
      if [ ! -f ${ORIGIN_INVENTORY_PATH}/multinode5.yml ]
      then
        printf "Required inventory file multinode5.yml not found, aborting script execution...\n" | tee -a ${LOG_FILE}
        exit
      fi
      if [ "${#IP_ARRAY[@]}" != 5 ] || [ "${#FQDN_ARRAY[@]}" != 5 ]
      then
        printf "Number of ip addresses and hostnames in ${CONFIG_FILE} need to be 5, aborting script execution" | tee -a ${LOG_FILE}
        exit
      fi
      printf "Using multinode template...\n" | tee -a ${LOG_FILE}
      cp ${ORIGIN_INVENTORY_PATH}/multinode5.yml ${INVENTORY_FILE}	
    elif [ "${SETUP}" = "singlenode" ]
    then
      if [ ! -f ${ORIGIN_INVENTORY_PATH}/singlenode.yml ]
      then
        printf "Required inventory file singlenode.yml not found, aborting script execution...\n" | tee -a ${LOG_FILE}
        exit
      fi
      if [ "${#IP_ARRAY[@]}" != 1 ] || [ "${#FQDN_ARRAY[@]}" != 1 ]
      then
        printf "Number of ip addresses and hostnames in ${CONFIG_FILE} need to be 1, aborting script execution" | tee -a ${LOG_FILE}
        exit
      fi
      printf "Using singlenode template...\n" | tee -a ${LOG_FILE}
      cp ${ORIGIN_INVENTORY_PATH}/singlenode.yml ${INVENTORY_FILE}
    fi
  fi

  #Generating inventory file
  printf "Generating ${INVENTORY_FILE}...\n" >> ${LOG_FILE}
  #Updating ansible_user
  sed -i "s/\(ansible_user: \).*/\1${ANSIBLE_USER}/" ${INVENTORY_FILE}
  #Updating database_node
  sed -i "s/\(<database_node_fqdn>\)/${DATABASE_HOST_FQDN}/" ${INVENTORY_FILE}
  #Updating proxy_required
  sed -i "s/\(proxy_required: \).*/\1${PROXY_REQUIRED}/" ${INVENTORY_FILE}
  #Upadating local
  sed -i "s/\(local: \).*/\1${local}/" ${INVENTORY_FILE}
  #Upadating cdh_version
  sed -i "s/\(cdh_major_version: \).*/\1${CDH_MAJOR_VERSION}/" ${INVENTORY_FILE}
  
  #Updating cdh_full_version
  if [ "${CDH_MAJOR_VERSION}" = "6" ]
  then
    sed -i "s/\(cdh_full_version: \).*/\1${CDH6_FULL_VERSION}/" ${INVENTORY_FILE}
    sed -i "s/\(cm_full_version: \).*/\1${CM6_FULL_VERSION}/" ${INVENTORY_FILE}
    sed -i "s/\(cm_major_version: \).*/\16/" ${INVENTORY_FILE}
    sed -i "s/\(parcel_filename: \).*/\1${CDH6_PARCEL_FILENAME}/" ${INVENTORY_FILE}
  elif [ "${CDH_MAJOR_VERSION}" = "7" ]
  then
    sed -i "s/\(cdh_full_version: \).*/\1${CDH7_FULL_VERSION}/" ${INVENTORY_FILE}
    sed -i "s/\(cm_full_version: \).*/\1${CM7_FULL_VERSION}/" ${INVENTORY_FILE}
    sed -i "s/\(cm_major_version: \).*/\17/" ${INVENTORY_FILE}
    sed -i "s/\(parcel_filename: \).*/\1${CDH7_PARCEL_FILENAME}/" ${INVENTORY_FILE}
  fi

  #Updating ip for cluster nodes
  if [ "${SETUP}" = "singlenode" ] 
  then
    sed -i "s/\(ansible_host: \)<.*/\1${IP_ARRAY[0]}/" ${INVENTORY_FILE}
    sed -i "s/\(<cluster_node_fqdn>\)/${FQDN_ARRAY[0]}/" ${INVENTORY_FILE}
  elif [ "${SETUP}" = "multinode" ]
  then
    for IP in ${IP_ARRAY[@]}
    do
      sed -i "0,/ansible_host: </{s/\(ansible_host: \)<.*/\1${IP}/}" ${INVENTORY_FILE}
    done
    #Updating fqdn for cluster nodes
    for FQDN in ${FQDN_ARRAY[@]}
    do
      sed -i "0,/<cluster_node_fqdn>/{s/\(<cluster_node_fqdn>\)/$FQDN/}" ${INVENTORY_FILE}
    done
  fi
  printf "Successfully generated new inventory file ${INVENTORY_FILE}...\n" | tee -a ${LOG_FILE}

  #SSH to the cluster nodes
  printf "Establishing SSH connection to cluster machines...\n" | tee -a ${LOG_FILE}
  for IP in ${IP_ARRAY[@]}
  do
    ssh -t -t -o StrictHostKeyChecking=no -o ConnectTimeout=15 ${ANSIBLE_USER}@${IP} &>/dev/null <<EOF
exit
EOF
    if [ ${?} == 255 ]
    then
      printf "SSH to machine ${IP} failed, machine not reachable...\n" | tee -a ${LOG_FILE}
      printf "Aborting script execution\n" | tee -a ${LOG_FILE}
      exit
    fi
  done
  printf "SSH connection to cluster machines successful...\n" | tee -a ${LOG_FILE}

  #Check if there is a cloudera-agent already running when deploying on stage 1 or 2
  for IP in ${IP_ARRAY[@]}
  do
    if [ "${DEPLOYMENT_STAGE}" = "1" ] || [ "${DEPLOYMENT_STAGE}" = "2" ]
    then
      STATE=$(systemctl --host ${ANSIBLE_USER}@"${IP}" show -p SubState cloudera-scm-agent | cut -d'=' -f2)
      if [ "${STATE}" = "running" ]
      then
        printf "Cloudera instance at ${IP} running, aborting script execution...\n" | tee -a ${LOG_FILE}
        exit
      fi
    fi
  done
  #printf the current config file
  printf "Validation successful\n"
  #echo line for readability
  echo ${LINE} | tee -a ${LOG_FILE}
done

#########################################################
#Loops over all created inventory files
#Executes the cloudera-cluster playbook to deploy cluster
#Ansible is run in the background and logs to LOG_FILE
#########################################################
 COUNTER=0
 for INVENTORY_FILE in ${INVENTORY_FILE_ARRAY[@]}
 do
   #Determine LOG_FILE for logging
   LOG_FILE=${LOG_FILE_ARRAY[$COUNTER]}
   #Determine CLUSTER_NAME
   CLUSTER_NAME=$(echo ${LOG_FILE_ARRAY[$COUNTER]} | cut -f2 -d / | cut -f1 -d .)
   DEPLOYMENT=$(echo ${DEPLOYMENT_ARRAY[$COUNTER]})
   #Execute ansible script which deploys cluster
   if [ "${DEPLOYMENT}" = "basis" ]
   then
     ansible-playbook -i ${ORIGIN_INVENTORY_PATH}/common.yml -i ${INVENTORY_FILE} ansible/local-setup/hadoop-basis-local.yml -v &>> ${LOG_FILE} &
     printf "Deploying ${CLUSTER_NAME} for ${DEPLOYMENT} local with ansible\n"
   elif [ "${DEPLOYMENT}" = "administration" ]
   then
     ansible-playbook -i ${ORIGIN_INVENTORY_PATH}/common.yml -i ${INVENTORY_FILE} ansible/local-setup/hadoop-administration-local.yml -v &>> ${LOG_FILE} &
     printf "Deploying ${CLUSTER_NAME} for ${DEPLOYMENT} local with ansible\n"
   elif [ "${DEPLOYMENT}" = "administration_stage3" ]
   then
     ansible-playbook -i ${ORIGIN_INVENTORY_PATH}/common.yml -i ${INVENTORY_FILE} ansible/local-setup/hadoop-administration_stage3-local.yml -v &>> ${LOG_FILE} &
     printf "Deploying ${CLUSTER_NAME} for ${DEPLOYMENT} local with ansible\n"
   elif [ "${DEPLOYMENT}" = "spark" ]
   then
     ansible-playbook -i ${ORIGIN_INVENTORY_PATH}/common.yml -i ${INVENTORY_FILE} ansible/local-setup/spark-local.yml -v &>> ${LOG_FILE} &
     printf "Deploying ${CLUSTER_NAME} for ${DEPLOYMENT} local with ansible\n"
   elif [ "${DEPLOYMENT}" = "nosql" ]
   then
     ansible-playbook -i ${ORIGIN_INVENTORY_PATH}/common.yml -i ${INVENTORY_FILE} ansible/local-setup/nosql-local.yml -v &>> ${LOG_FILE} &
     printf "Deploying ${CLUSTER_NAME} for ${DEPLOYMENT} local with ansible\n"
   elif [ "${DEPLOYMENT}" = "ml" ]
   then
     ansible-playbook -i ${ORIGIN_INVENTORY_PATH}/common.yml -i ${INVENTORY_FILE} ansible/local-setup/ml-local.yml -v &>> ${LOG_FILE} &
     printf "Deploying ${CLUSTER_NAME} for ${DEPLOYMENT} local with ansible\n"
   elif [ "${DEPLOYMENT}" = 1 ]
   then
     # Install only common-roles
     ansible-playbook -i ${ORIGIN_INVENTORY_PATH}/common.yml -i ${INVENTORY_FILE} ansible/cloudera/common-roles.yml -v &>> ${LOG_FILE} &
     printf "Deploying ${CLUSTER_NAME} to stage: ${DEPLOYMENT} with ansible\n"
   elif [ "${DEPLOYMENT}" = 2 ]
   then
     # Install common-roles and cloudera-manager (cloudera-scm-server and cloudera-scm-agent)
     # This works for single node and multi node setups
     ansible-playbook -i ${ORIGIN_INVENTORY_PATH}/common.yml -i ${INVENTORY_FILE} ansible/cloudera/cloudera-manager.yml -v &>> ${LOG_FILE} &
     printf "Deploying ${CLUSTER_NAME} to stage: ${DEPLOYMENT} with ansible\n"
   elif [ "${DEPLOYMENT}" = 3 ]
   then
     # Install common-roles, cloudera-manager and cloudera-cluster (complete CDH cluster setup)
     # This works for single node and multi node setups
     ansible-playbook -i ${ORIGIN_INVENTORY_PATH}/common.yml -i ${INVENTORY_FILE} ansible/cloudera/cloudera-cluster.yml -v &>> ${LOG_FILE} &
     printf "Deploying ${CLUSTER_NAME} to stage: ${DEPLOYMENT} with ansible\n"
   fi

   printf "Logfile: ${LOG_FILE}\n"
   #Appends the PID of the ansible process to PID_ARRAY
   PID_ARRAY+=(${!})
   ((COUNTER+=1))
   echo ${LINE} | tee -a ${LOG_FILE}
 done

echo ${LINE}

#################################################
#Loops over PID_ARRAY
#Checks if a process has terminated
#Checks if the cluster deployment was successfull
#################################################
END=0
while [ ${END} -lt ${#PID_ARRAY[@]} ]
do
  sleep 60
  END=0
  for PID in ${PID_ARRAY[@]}
  do
    ARRAY_INDEX=$(getIndex "${PID_ARRAY[@]}")
    CLUSTER_NAME=$(echo ${LOG_FILE_ARRAY[$ARRAY_INDEX]} | cut -f2 -d / | cut -f1 -d .)
    LOG_FILE=${LOG_FILE_ARRAY[$ARRAY_INDEX]}
    if ! ps -p ${PID} > /dev/null
    then
      printf "Deployment of ${CLUSTER_NAME} terminated\n"
      printf "PID ${PID}\n"
      SUCCESS=$(grep "failed=1" ${LOG_FILE} | wc -l)
      if [ ${SUCCESS} -eq 0 ]
      then  
        printf "${CLUSTER_NAME} deployment finished successfully\n"
      elif [ ${SUCCESS} -ne 0 ]
      then
        printf "${CLUSTER_NAME} deployment failed, please review the log-file ${LOG_FILE}\n"
      else
        printf "${CLUSTER_NAME} deployment process finished, please review ${LOG_FILE}\n"
      fi
      ((END+=1))
    else
      printf "Deployment of ${CLUSTER_NAME} still running\n"
      printf "PID ${PID}\n"
    fi
    echo ${LINE}
  done
done

#Script execution complete
printf "Finished deployment of clusters\n"
echo ${LINE}
exit 0
