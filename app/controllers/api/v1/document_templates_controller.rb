class Api::V1::DocumentTemplatesController < ApplicationController
  before_action :set_template, only: [:show, :update, :destroy]

  # GET /api/v1/document_templates
  def index
    company = ActsAsTenant.current_tenant

    # Auto-initialize templates if none exist
    if DocumentTemplate.where(company: company).empty?
      DocumentTemplate.initialize_for_company(company)
    end

    @templates = DocumentTemplate.active
    @templates = @templates.by_type(params[:template_type]) if params[:template_type].present?

    render json: @templates.map { |template| template_json(template) }
  end

  # GET /api/v1/document_templates/:id
  def show
    render json: template_json(@template, include_content: true)
  end

  # POST /api/v1/document_templates
  def create
    @template = DocumentTemplate.new(template_params)
    @template.company = current_company

    if @template.save
      render json: template_json(@template, include_content: true), status: :created
    else
      render json: { errors: @template.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # PATCH /api/v1/document_templates/:id
  def update
    if @template.update(template_params)
      render json: template_json(@template, include_content: true)
    else
      render json: { errors: @template.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # DELETE /api/v1/document_templates/:id
  def destroy
    @template.soft_delete!
    render json: { message: 'Template deleted successfully' }
  end

  private

  def set_template
    @template = DocumentTemplate.find(params[:id])
  end

  def template_params
    params.require(:document_template).permit(
      :name,
      :description,
      :template_type,
      :content,
      :custom_css,
      :active,
      variables: {}
    )
  end

  def template_json(template, include_content: false)
    json = {
      id: template.id,
      name: template.name,
      description: template.description,
      template_type: template.template_type,
      active: template.active,
      created_at: template.created_at,
      updated_at: template.updated_at
    }

    if include_content
      json[:content] = template.content
      json[:custom_css] = template.custom_css
      json[:variables] = template.variables
    end

    json
  end
end
