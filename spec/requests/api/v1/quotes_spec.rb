require 'rails_helper'

RSpec.describe "Api::V1::Quotes", type: :request do
  describe "GET /index" do
    it "returns http success" do
      get "/api/v1/quotes/index"
      expect(response).to have_http_status(:success)
    end
  end

  describe "GET /show" do
    it "returns http success" do
      get "/api/v1/quotes/show"
      expect(response).to have_http_status(:success)
    end
  end

  describe "GET /create" do
    it "returns http success" do
      get "/api/v1/quotes/create"
      expect(response).to have_http_status(:success)
    end
  end

  describe "GET /update" do
    it "returns http success" do
      get "/api/v1/quotes/update"
      expect(response).to have_http_status(:success)
    end
  end

  describe "GET /destroy" do
    it "returns http success" do
      get "/api/v1/quotes/destroy"
      expect(response).to have_http_status(:success)
    end
  end

  describe "GET /accept" do
    it "returns http success" do
      get "/api/v1/quotes/accept"
      expect(response).to have_http_status(:success)
    end
  end

  describe "GET /decline" do
    it "returns http success" do
      get "/api/v1/quotes/decline"
      expect(response).to have_http_status(:success)
    end
  end

  describe "GET /convert" do
    it "returns http success" do
      get "/api/v1/quotes/convert"
      expect(response).to have_http_status(:success)
    end
  end

  describe "GET /generate_pdf" do
    it "returns http success" do
      get "/api/v1/quotes/generate_pdf"
      expect(response).to have_http_status(:success)
    end
  end

  describe "GET /email" do
    it "returns http success" do
      get "/api/v1/quotes/email"
      expect(response).to have_http_status(:success)
    end
  end

end
