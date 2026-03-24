class Api::V1::DocumentNumberSequencesController < ApplicationController
  before_action :set_sequence, only: [:show, :update, :reset, :preview]

  # GET /api/v1/document_number_sequences
  def index
    company = ActsAsTenant.current_tenant

    # Auto-initialize sequences if none exist
    if DocumentNumberSequence.where(company: company).empty?
      DocumentNumberSequence.initialize_for_company(company)
    end

    @sequences = DocumentNumberSequence.all
    render json: @sequences.map { |seq| sequence_json(seq) }
  end

  # GET /api/v1/document_number_sequences/:id
  def show
    render json: sequence_json(@sequence)
  end

  # PATCH /api/v1/document_number_sequences/:id
  def update
    if @sequence.update(sequence_params)
      render json: sequence_json(@sequence)
    else
      render json: { errors: @sequence.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # POST /api/v1/document_number_sequences/:id/reset
  def reset
    new_number = params[:new_number]&.to_i || 1
    @sequence.reset_sequence!(new_number)
    render json: { message: 'Sequence reset successfully', sequence: sequence_json(@sequence) }
  end

  # GET /api/v1/document_number_sequences/:id/preview
  def preview
    render json: {
      current_preview: @sequence.preview_next_number,
      sequence_type: @sequence.sequence_type,
      current_number: @sequence.current_number,
      format_pattern: @sequence.format_pattern
    }
  end

  private

  def set_sequence
    @sequence = DocumentNumberSequence.find(params[:id])
  end

  def sequence_params
    params.require(:document_number_sequence).permit(
      :prefix,
      :format_pattern,
      :current_number,
      :year_reset
    )
  end

  def sequence_json(sequence)
    {
      id: sequence.id,
      sequence_type: sequence.sequence_type,
      prefix: sequence.prefix,
      format_pattern: sequence.format_pattern,
      current_number: sequence.current_number,
      year_reset: sequence.year_reset,
      preview: sequence.preview_next_number,
      created_at: sequence.created_at,
      updated_at: sequence.updated_at
    }
  end
end
