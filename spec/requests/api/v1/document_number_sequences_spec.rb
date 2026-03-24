require 'rails_helper'

RSpec.describe "Api::V1::DocumentNumberSequences", type: :request do
  describe "GET /index" do
    it "returns http success" do
      get "/api/v1/document_number_sequences/index"
      expect(response).to have_http_status(:success)
    end
  end

  describe "GET /show" do
    it "returns http success" do
      get "/api/v1/document_number_sequences/show"
      expect(response).to have_http_status(:success)
    end
  end

  describe "GET /update" do
    it "returns http success" do
      get "/api/v1/document_number_sequences/update"
      expect(response).to have_http_status(:success)
    end
  end

  describe "GET /reset" do
    it "returns http success" do
      get "/api/v1/document_number_sequences/reset"
      expect(response).to have_http_status(:success)
    end
  end

  describe "GET /preview" do
    it "returns http success" do
      get "/api/v1/document_number_sequences/preview"
      expect(response).to have_http_status(:success)
    end
  end

end
