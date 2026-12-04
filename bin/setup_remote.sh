#!/bin/bash

# setup_remote.sh

ip=${ip:-server1}
user=mangosteen
# 容器中部署目录 $version 由环境变量传递
root=/home/$user/deploys/$version
# 应用容器名称
container_name=mangosteen-prod-1
# 数据库容器名称
db_container_name=db-for-mangosteen
# api文档网站容器 nginx for api doc website
nginx_container_name=mangosteen-nginx-1
MANGOSTEEN_RUBY_SEVER_PORT=3000
MANGOSTEEN_RUBY_API_DOC_WEBSITE_PORT=8080

# 设置环境变量到 ~/.bashrc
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
set_env MANGOSTEEN_RUBY_SEVER_PORT
set_env DB_HOST
set_env DB_PASSWORD
set_env RAILS_MASTER_KEY '请将 config/credentials/production.key 的内容复制到这里'
echo "已设置数据库名称 $DB_HOST, 密码 *******, 加密密钥 *******，见 ~/.bashrc"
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
title 'app: docker build'
docker build $root -t mangosteen:$version
echo "应用镜像 mangosteen:$version 已构建成功"
###
# 判断是否已存在运行应用容器，存在就删除
if [ "$(docker ps -aq -f name=^$container_name$)" ]; then
  title 'app: docker rm'
  docker rm -f $container_name
  echo "旧应用容器 $container_name 已删除"
fi
###
title 'app: docker run'
docker run -d -p $MANGOSTEEN_RUBY_SEVER_PORT:3000 \
            --network=network1 \
            --name=$container_name \
            -e DB_HOST=$DB_HOST \
            -e DB_PASSWORD=$DB_PASSWORD \
            -e RAILS_MASTER_KEY=$RAILS_MASTER_KEY \
            mangosteen:$version
echo "应用容器 $container_name 已运行成功，宿主机端口:容器端口，已映射为 $MANGOSTEEN_RUBY_SEVER_PORT:3000"
###
echo
echo "是否要更新数据库？[y/N]"
read ans
case $ans in
    y|Y|1  )  echo "yes"; title '更新数据库'; docker exec $container_name bin/rails db:create db:migrate ;;
    n|N|2  )  echo "no" ;;
    ""     )  echo "no" ;;
esac
# 判断是否已存在运行api文档容器，存在就删除
if [ "$(docker ps -aq -f name=^$nginx_container_name$)" ]; then
  title 'app: docker rm'
  docker rm -f $nginx_container_name
  echo "旧应用容器 $nginx_container_name 已删除"
fi
###
title 'api-doc-website: docker run'
docker run -d -p $MANGOSTEEN_RUBY_API_DOC_WEBSITE_PORT:80 \
            --network=network1 \
            --name=$nginx_container_name \
            -v /home/$user/deploys/$version/api:/usr/share/nginx/html:ro \
            nginx:latest
echo "api文档网站容器 $nginx_container_name 已运行成功，宿主机端口:容器端口，已映射为 $MANGOSTEEN_RUBY_API_DOC_WEBSITE_PORT:80"
echo "可查看api文档网站地址 http://$ip:$MANGOSTEEN_RUBY_API_DOC_WEBSITE_PORT"
###
title '全部部署脚本执行完毕'
