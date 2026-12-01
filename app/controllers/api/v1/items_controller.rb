class Api::V1::ItemsController < ApplicationController
  # 分页查询账目.
  # @return [Object]
  def index
    current_user_id = request.env["current_user_id"]
    return render status: :unauthorized, json: { errors: "Invalid JWT" } if current_user_id.nil?
    items = Item
      .where(user_id: current_user_id)
      .where({ created_at: params[:created_after]..params[:created_before] })
      .page(params[:page])
    render json: {
      resources: items,
      pager: {
        page: params[:page] || 1,
        per_page: Item.default_per_page,
        count: Item
          .where(user_id: current_user_id)
          .count
      }
    }
  end

  # 创建账目.
  # @raise [ActiveRecord::RecordInvalid]
  # @return [Object]
  def create
    current_user_id = request.env["current_user_id"]
    all_user_tag_ids = Tag
      .where(user_id: current_user_id)
      .map(&:id)
    tags_id = params[:tags_id] || []
    item = Item.new params.permit(:amount, :happened_at, :note, tags_id: [])
    item.user_id = current_user_id
  return render json: { resource: item } if item.save!
  # rescue ActiveRecord::RecordInvalid => e
  #   return render json: { errors: e.record.errors.full_messages }, status: :forbidden unless
  #     tags_id & all_user_tag_ids == tags_id
  render json: { errors: item.errors }, status: :unprocessable_content
  end

  # TODO: 添加更多方法
end
