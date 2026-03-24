class Api::V1::PricingStructuresController < ApplicationController
  before_action :authenticate_user!
  before_action :set_pricing_structure, only: [:show, :update, :destroy, :clone]

  # GET /api/v1/pricing_structures
  def index
    @structures = PricingStructure
      .includes(:pricing_tiers)
      .active
      .order(name: :asc)
      .page(params[:page])
      .per(params[:per_page] || 25)

    render json: {
      pricing_structures: @structures.map { |s| serialize_structure(s) },
      meta: pagination_meta(@structures)
    }
  end

  # GET /api/v1/pricing_structures/:id
  def show
    render json: { pricing_structure: serialize_structure(@structure, include_tiers: true) }
  end

  # POST /api/v1/pricing_structures
  def create
    @structure = PricingStructure.new(structure_params)

    if @structure.save
      render json: { pricing_structure: serialize_structure(@structure, include_tiers: true) }, status: :created
    else
      render json: { errors: @structure.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # PATCH /api/v1/pricing_structures/:id
  def update
    if @structure.update(structure_params)
      render json: { pricing_structure: serialize_structure(@structure, include_tiers: true) }
    else
      render json: { errors: @structure.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # DELETE /api/v1/pricing_structures/:id
  def destroy
    # Check if any products are using this structure
    if @structure.products.any?
      render json: {
        error: 'Cannot delete pricing structure that is in use by products',
        products_count: @structure.products.count
      }, status: :unprocessable_entity
    else
      @structure.soft_delete
      head :no_content
    end
  end

  # POST /api/v1/pricing_structures/:id/clone
  def clone
    new_structure = @structure.dup
    new_structure.name = "#{@structure.name} (Copy)"
    new_structure.active = false

    ActiveRecord::Base.transaction do
      new_structure.save!

      # Clone all tiers
      @structure.pricing_tiers.each do |tier|
        new_tier = tier.dup
        new_tier.pricing_structure = new_structure
        new_tier.save!
      end
    end

    render json: { pricing_structure: serialize_structure(new_structure, include_tiers: true) }, status: :created
  rescue => e
    render json: { errors: [e.message] }, status: :unprocessable_entity
  end

  # POST /api/v1/pricing_structures/:id/apply_to_products
  def apply_to_products
    @structure = PricingStructure.find(params[:id])
    product_ids = params[:product_ids] || []

    if product_ids.empty?
      return render json: { error: 'No product IDs provided' }, status: :unprocessable_entity
    end

    products = Product.where(id: product_ids)
    products.update_all(pricing_structure_id: @structure.id)

    render json: {
      message: "Pricing structure applied to #{products.count} products",
      products_count: products.count
    }
  end

  private

  def set_pricing_structure
    @structure = PricingStructure.find(params[:id])
  end

  def structure_params
    params.require(:pricing_structure).permit(
      :name,
      :description,
      :active,
      pricing_tiers_attributes: [
        :id,
        :min_duration,
        :max_duration,
        :duration_unit,
        :price_per_unit_cents,
        :price_per_unit_currency,
        :price_multiplier,
        :position,
        :_destroy
      ]
    )
  end

  def serialize_structure(structure, include_tiers: false)
    data = {
      id: structure.id,
      name: structure.name,
      description: structure.description,
      active: structure.active,
      products_count: structure.products.count,
      created_at: structure.created_at,
      updated_at: structure.updated_at
    }

    if include_tiers
      data[:pricing_tiers] = structure.pricing_tiers.map { |tier| serialize_tier(tier) }
    end

    data
  end

  def serialize_tier(tier)
    {
      id: tier.id,
      min_duration: tier.min_duration,
      max_duration: tier.max_duration,
      duration_unit: tier.duration_unit,
      price_per_unit_cents: tier.price_per_unit_cents,
      price_per_unit_currency: tier.price_per_unit_currency,
      price_multiplier: tier.price_multiplier&.to_f,
      position: tier.position,
      description: tier_description(tier)
    }
  end

  def tier_description(tier)
    duration_str = if tier.max_duration
      "#{tier.min_duration}-#{tier.max_duration} #{tier.duration_unit}s"
    else
      "#{tier.min_duration}+ #{tier.duration_unit}s"
    end

    price_str = if tier.price_per_unit_cents
      Money.new(tier.price_per_unit_cents, tier.price_per_unit_currency).format
    elsif tier.price_multiplier
      "#{(tier.price_multiplier * 100).round(1)}% of base price"
    else
      "Unknown"
    end

    "#{duration_str}: #{price_str}"
  end

  def pagination_meta(collection)
    {
      current_page: collection.current_page,
      next_page: collection.next_page,
      prev_page: collection.prev_page,
      total_pages: collection.total_pages,
      total_count: collection.total_count
    }
  end
end
