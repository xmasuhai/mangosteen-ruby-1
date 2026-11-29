class Api::V1::TagsController < ApplicationController
  # 获取标签.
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

  # 创建标签.
  # @return [Object?]
  def create
    current_user = User.find request.env["current_user_id"]
    return render status :unauthorized, json: { errors: "Invalid JWT" } if current_user.nil?

    tag = Tag.create name: params[:name], sign: params[:sign], user_id: current_user.id
    if tag.save
      render json: { resource: tag }, status: :ok
    else
      render json: { errors: tag.errors }, status: :unprocessable_entity # 422
    end
  end
end
