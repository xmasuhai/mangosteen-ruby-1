class Api::V1::TagsController < ApplicationController
  # 获取标签列表.
  # @return [Object]
  def index
    current_user = User.find request.env["current_user_id"]
    return render status :unauthorized, json: { errors: "Invalid JWT" } if current_user.nil?
    tags = Tag
      .where(user_id: current_user.id)
      .page(params[:page])

    render json: {
      resources: tags,
      pager: {
        page: params[:page] || 1,
        per_page: Tag.default_per_page,
        count: Tag
          .where(user_id: current_user.id)
          .count
      }
    }
  end

  # 获取单个标签.
  # @return [Object]
  def show
    tag = Tag.find params[:id]
    return render status: :forbidden, json: { errors: "Invalid JWT" } unless
      tag.user_id == request.env["current_user_id"]
    render json: { resource: tag }
  end

  # 创建标签.
  # @return [Object?]
  def create
    current_user = User.find request.env["current_user_id"]
    return render status: :unauthorized, json: { errors: "Invalid JWT" } if current_user.nil?

    tag = Tag.create name: params[:name], sign: params[:sign], user_id: current_user.id
    if tag.save
      render json: { resource: tag }, status: :ok
    else
      render json: { errors: tag.errors }, status:  :unprocessable_content # :unprocessable_entity # 旧版 422
    end
  end

  # 修改标签.
  # @raise [StandardError]
  # @return [Object]
  def update
    current_user = User.find request.env["current_user_id"]
    return render status: :unauthorized, json: { errors: "Invalid JWT" } if current_user.nil?

    others_tag = Tag
      .where.not(user_id: current_user.id)
      .find params[:id] rescue nil
    tag = Tag
      .where(user_id: current_user.id)
      .find params[:id] rescue nil

    return render status: :forbidden, json: { errors: "Forbidden" } if tag.nil? && !others_tag.nil?
    return render status: :not_found, json: { errors: "Not Found" } if tag.nil? && others_tag.nil?

    tag.update params.permit(:name, :sign)
    if tag.errors.empty?
      render json: { resource: tag }
    else
      render json: { errors: tag.errors }, status: :unprocessable_content # :unprocessable_entity # 旧版 422
    end
  end

  # 删除标签.
  # @raise [StandardError]
  # @return [Object]
  def destroy
    current_user = User.find request.env["current_user_id"]
    return render status: :unauthorized, json: { errors: "Invalid JWT" } if current_user.nil?

    others_tag = Tag
      .where.not(user_id: current_user.id)
      .find params[:id] rescue nil
    tag = Tag
      .where(user_id: current_user.id)
      .find params[:id] rescue nil

    return render status: :forbidden, json: { errors: "Forbidden" } if tag.nil? && !others_tag.nil?
    return render status: :not_found, json: { errors: "Not Found" } if tag.nil? && others_tag.nil?
    tag.deleted_at = Time.now
    if tag.save && tag.deleted_at.present?
      render json: { resource: tag }, status: :ok
    else
      render json: { errors: tag.errors }, status:  :unprocessable_content # :unprocessable_entity # 旧版 422
    end
  end
end
