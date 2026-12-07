#!/bin/bash

# pack_for_remote.sh

# 获取当前脚本所在的绝对路径
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# 导入工具脚本
# 直接在同级目录下找 tool_scripts
source "$SCRIPT_DIR/tool_scripts/title.sh"
source "$SCRIPT_DIR/tool_scripts/timer.sh"
source "$SCRIPT_DIR/tool_scripts/set_env.sh"

timer.start "远程打包"

# 注意修改 user 和 ip（云服务器公网）
# user=mangosteen
# ip=121.196.236.94
# ip=server1 # cat /etc/hosts 已映射ip
# 带默认值的声明
user=${user:-mangosteen}
ip=${ip:-server1}
# 时间作为唯一的部署版本号
time=$(date +'%Y%m%d-%H%M%S')
# 容器部署临时缓存目录
cache_dir=tmp/deploy_cache
# 压缩包文件名：容器中压缩包的完整输出路径
dist=$cache_dir/mangosteen-$time.tar.gz
# bin 获取当前脚本所在的绝对或相对路径（通常是容器项目 bin 目录）
current_dir=$(dirname $0)
# 远程部署目标：容器中部署目录的完整路径，time 为版本号
deploy_dir=/home/$user/deploys/$time
# 依赖配置文件：容器中 Gemfile 的完整路径
gemfile=$current_dir/../Gemfile
gemfile_lock=$current_dir/../Gemfile.lock
# 本地缓存的依赖包目录：容器中 vendor/cache 目录的完整路径
vendor_dir=$current_dir/../vendor
vendor_1=rspec_api_documentation
api_dir=$current_dir/../doc/api

###
title '创建本地缓存目录'
mkdir -p $cache_dir
echo "已创建容器部署临时缓存目录 $cache_dir"
###
title '打包源代码'
tar --exclude="tmp/cache/*" --exclude="tmp/deploy_cache/*" --exclude="vendor/*" -cz -f $dist *
echo "源代码已打包为 $dist"
###
title "打包本地依赖 ${vendor_1}"
# 将项目依赖的 Gem 包下载并缓存到 vendor 目录，确保依赖不变时，远程机器无需再次联网下载
bundle cache --quiet
tar -cz -f "$vendor_dir/cache.tar.gz" -C ./vendor cache
tar -cz -f "$vendor_dir/$vendor_1.tar.gz" -C ./vendor $vendor_1
echo "本地依赖已打包为 $vendor_dir/cache.tar.gz 和 $vendor_dir/$vendor_1.tar.gz"
###
title '创建远程目录'
ssh $user@$ip "mkdir -p $deploy_dir/vendor"  # 在服务器上递归创建部署目录和依赖缓存目录
echo "已创建远程目录 $deploy_dir"
###
title '1.上传源码压缩包和依赖配置文件'
scp $dist $user@$ip:$deploy_dir/
echo "源码压缩包已上传至 $deploy_dir ， 包含文件 $gemfile, $gemfile_lock"
yes | rm $dist
echo "已删除本地生成的压缩包，释放空间"
scp $gemfile $user@$ip:$deploy_dir/  # 上传 Gemfile
scp $gemfile_lock $user@$ip:$deploy_dir/ # 上传 Gemfile.lock
# 递归上传所有缓存的依赖包 #分别上传 cache.tar.gz 和 $vendor_1.tar.gz
scp -r $vendor_dir/cache.tar.gz $user@$ip:$deploy_dir/vendor/
yes | rm $vendor_dir/cache.tar.gz
scp -r $vendor_dir/$vendor_1.tar.gz $user@$ip:$deploy_dir/vendor/
yes | rm $vendor_dir/$vendor_1.tar.gz
echo "源码压缩包和依赖配置文件已上传至 $deploy_dir ， 本地缓存文件已删除，释放空间"
###
title '2.上传 Dockerfile'
scp $current_dir/../config/host.Dockerfile $user@$ip:$deploy_dir/Dockerfile
echo "host.Dockerfile 已上传至 $deploy_dir 并重命名为 Dockerfile"
###
title '3.上传 setup 脚本'
scp -r $current_dir/tool_scripts $user@$ip:$deploy_dir/
scp $current_dir/setup_remote.sh $user@$ip:$deploy_dir/
echo "在远程服务器执行的安装脚本 setup_remote.sh 已上传至 $deploy_dir"
###
title '上传 API 文档'
scp -r $api_dir $user@$ip:$deploy_dir/
echo "API 文档已上传至 $deploy_dir/doc/api"
###
title '4.上传版本号'
ssh $user@$ip "echo $time > $deploy_dir/version"
echo "版本文件 version 已上传至 $deploy_dir/version ，版本号为 $time"
###
title "打包工作已全部完成，已推送到远程"
end=$EPOCHREALTIME
timer.end "远程打包"
###
title '将要开始执行远程脚本'
echo "远程脚本已开始执行，请耐心等待..."
ssh $user@$ip "export version=$time; /bin/bash $deploy_dir/setup_remote.sh"
###
