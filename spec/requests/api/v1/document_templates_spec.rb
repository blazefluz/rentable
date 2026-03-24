require 'rails_helper'

RSpec.describe "Api::V1::DocumentTemplates", type: :request do
  describe "GET /index" do
    it "returns http success" do
      get "/api/v1/document_templates/index"
      expect(response).to have_http_status(:success)
    end
  end

  describe "GET /show" do
    it "returns http success" do
      get "/api/v1/document_templates/show"
      expect(response).to have_http_status(:success)
    end
  end

  describe "GET /create" do
    it "returns http success" do
      get "/api/v1/document_templates/create"
      expect(response).to have_http_status(:success)
    end
  end

  describe "GET /update" do
    it "returns http success" do
      get "/api/v1/document_templates/update"
      expect(response).to have_http_status(:success)
    end
  end

  describe "GET /destroy" do
    it "returns http success" do
      get "/api/v1/document_templates/destroy"
      expect(response).to have_http_status(:success)
    end
  end

  describe "GET /make_default" do
    it "returns http success" do
      get "/api/v1/document_templates/make_default"
      expect(response).to have_http_status(:success)
    end
  end

end
