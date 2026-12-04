#!/bin/bash

# setup_host.sh 初始化容器，配置为 host.Dockerfile

# 声明变量，注意在 docker 命令中，需要添加前缀 $ 使用
root=mangosteen_deploy
version=$(cat $root/version)
container_name=mangosteen-prod-1
db_container_name=db-for-mangosteen-host-prod
DB_HOST=$db_container_name
DB_PASSWORD=123456
HOST_PROD_PORT=3001

function set_env {
  name=$1
  hint=$2
  [[ ! -z "${!name}" ]] && return
  while [ -z "${!name}" ]; do
    [[ ! -z "$hint" ]] && echo "> 请输入 $name: $hint" || echo "> 请输入 $name:"
    read $name
  done
  sed -i "1s/^/export $name=${!name}\n/" ~/.bashrc
  echo "${name} 已保存至 ~/.bashrc"
}

function title {
  echo
  echo "###############################################################################"
  echo "## $1"
  echo "###############################################################################"
  echo
}

###
title '设置远程机器的环境变量'
set_env DB_HOST
set_env DB_PASSWORD
set_env RAILS_MASTER_KEY '请将 config/credentials/production.key 的内容复制到这里'
echo "已成功设置数据库名称 $DB_HOST, 数据库密码 *******, 加密密钥 *******"
###
title '创建数据库'
if [ "$(docker ps -aq -f name=^${DB_HOST}$)" ]; then
  echo "数据库 $DB_HOST 已存在"
else
  docker run -d --name $DB_HOST \
            --network=network1 \
            -e POSTGRES_USER=mangosteen \
            -e POSTGRES_DB=mangosteen_production \
            -e POSTGRES_PASSWORD=$DB_PASSWORD \
            -e PGDATA=/var/lib/postgresql/data/pgdata \
            -v mangosteen-data:/var/lib/postgresql/data \
            postgres:14
  echo "数据库 $DB_HOST 已创建成功"
fi
###
title 'docker build'
docker build $root -t mangosteen:$version
echo "镜像 mangosteen:$version 已构建成功"
if [ "$(docker ps -aq -f name=^mangosteen-prod-1$)" ]; then
  title 'docker rm'
  docker rm -f $container_name
  echo "旧容器 $container_name 已删除"
fi
###
title 'docker run'
docker run -d -p $HOST_PROD_PORT:3000 \
          --network=network1 \
          --name=$container_name \
          -e DB_HOST=$DB_HOST \
          -e DB_PASSWORD=$DB_PASSWORD \
          -e RAILS_MASTER_KEY=$RAILS_MASTER_KEY \
          mangosteen:$version
echo "容器 $container_name 已运行成功，宿主机端口:容器端口，已映射为 $HOST_PROD_PORT:3000"
###
echo "是否要更新数据库？[y/N]"
read ans
case $ans in
    y|Y|1  )  echo "yes"; title '更新数据库'; docker exec $container_name bin/rails db:create db:migrate ;;
    n|N|2  )  echo "no" ;;
    ""     )  echo "no" ;;
esac

title "全部执行完毕，确认是否正确配置 force_ssl，请访问宿主机端口 curl -v http://localhost:$HOST_PROD_PORT"
