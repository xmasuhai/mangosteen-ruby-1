class Api::V1::ItemsController < ApplicationController
  # 分页查询账目.
  # @return [Object]
  def index
    current_user_id = request.env["current_user_id"]
    return render status: :unauthorized, json: { errors: "Invalid JWT" } if current_user_id.nil?
    items = Item
      .where(user_id: current_user_id)
      .where({ happened_at: params[:happened_after]..params[:happened_before] })
      .page(params[:page])
    initValue = { expenses: 0, incomes: 0 }
    summary = items.inject (initValue) { | result, item|
      result[item.kind.to_sym] += item.amount
      result
    }
    summary[:balance] = summary[:expenses] - summary[:incomes]

    render json: {
      resources: items,
      summary:,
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
    render json: { resource: item } if item.save!
  rescue ActiveRecord::RecordInvalid => e
    return render json: { errors: record_errors_full_messages(e.record) },
      status: :forbidden unless tags_id & all_user_tag_ids == tags_id
    render json: { errors: e.record.errors }, status: :unprocessable_content
  end

  # 账目统计.
  # @return [Object]
  def summary
    current_user_id = request.env["current_user_id"]
    items = Item
      .where(user_id: current_user_id)
      .where(kind: params[:kind])
      .where({ happened_at: params[:happened_at_after]..params[:happened_at_before] })
    hash = Hash.new
    items.each do |item|
      if params[:group_by] == "happened_at"
        key = item
          &.happened_at
          &.in_time_zone("Beijing") # .in_time_zone("Asia/Shanghai")
          # .strftime("%Y-%m-%dT%H:%M:%S+08:00")
          &.strftime("%F") # 等价于 .strftime("%Y-%m-%d")
        hash[key] ||= 0
        hash[key] += item.amount
      # 注意分组字段为单数，区分于 items 属性 tags_id
      elsif params[:group_by] == "tag_id"
        item.tags_id.each do |tag_id|
          key = tag_id
          hash[key] ||= 0
          hash[key] += item.amount
        end
      end
    end
    sort_method = {
      "happened_at" => ->(a, b) { a[:happened_at] <=> b[:happened_at] },
      "tag_id" => ->(a, b) { b[:amount] <=> a[:amount] }
    }
    groups = hash
      .map { |key, value| { "#{params[:group_by]}": key, "amount": value } }
      .sort(&sort_method[params[:group_by]])

    render json: {
      groups:,
      summary: items.sum(:amount)
    }
  end

  # TODO: 添加更多方法

  private

  # Encapsulate the Law of Demeter chain: exception -> record -> errors -> full_messages
  def record_errors_full_messages(record)
    record.errors.full_messages
  end
end
