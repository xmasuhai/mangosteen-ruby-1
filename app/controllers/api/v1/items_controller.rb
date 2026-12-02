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
  render json: { resource: item } if item.save!
  rescue ActiveRecord::RecordInvalid => e
    return render json: { errors: e.record.errors.full_messages },
      status: :forbidden unless tags_id & all_user_tag_ids == tags_id
    render json: { errors: item.errors }, status: :unprocessable_content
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
      key = item
        .happened_at
        .in_time_zone("Beijing") # .in_time_zone("Asia/Shanghai")
        # .strftime("%Y-%m-%dT%H:%M:%S+08:00")
        .strftime("%F") # 等价于 .strftime("%Y-%m-%d")
      hash[key] ||= 0
      hash[key] += item.amount
    end
    groups = hash.map do |key, value| { "happened_at": key, "amount": value } end
    groups.sort! { |a, b| a[:happened_at] <=> b[:happened_at] }

    p("summary_______________________")
    p "hash"
    p hash
    p "groups"
    p groups
    p("_______________________summary")

# SQL
=begin
    connection = Item.connection
    group_key = "#{params[:group_by]}"
    order = group_key == "happened_at" ? "happened_at" : "first_position"
    groups = JSON.parse(connection.select_value(<<~SQL))
      SELECT COALESCE(
        json_agg(json_build_object(#{connection.quote(group_key)}, happened_at, 'amount', amount) ORDER BY #{order}),
        '[]'::json
      )
      FROM (
        SELECT to_char((happened_at AT TIME ZONE 'UTC') AT TIME ZONE 'Asia/Shanghai', 'YYYY-MM-DD"T"HH24:MI:SS"+08:00"') AS happened_at,
          SUM(amount) AS amount, MIN(item_position) AS first_position
        FROM (
          SELECT filtered_items.*, row_number() OVER () AS item_position
          FROM (#{items.to_sql}) AS filtered_items
        ) AS ordered_items
        GROUP BY 1
      ) AS grouped_items
    SQL
=end

    render json: {
      group: groups,
      total: {
        amount: items.sum(:amount)
      }
    }
  end

  # TODO: 添加更多方法
end
