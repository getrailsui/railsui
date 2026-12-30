Railsui::Engine.routes.draw do
  resource :configuration, only: :create
  resource :systems, only: :show
  resource :routes, only: :show
  get :pages, to: 'pages#show'

  namespace :systems do
    get :components
    get :content
    get :forms
    get :icons
    get :scaffolds

    namespace :authentication do
      get :overview

      namespace :devise do
        get :confirmation
        get :edit
        get :overview
        get :change_password
        get :reset_password
        get :signin
        get :signup
        get :unlocks
      end

      namespace :static do
        get :confirmation
        get :edit
        get :overview
        get :change_password
        get :reset_password
        get :signin
        get :signup
        get :unlocks
      end
    end

    namespace :content do
      get :image
      get :table
      get :typography
    end

    namespace :forms do
      get :action_text
      get :checkbox
      get :form_builder
      get :input_group
      get :input
      get :radio
      get :select
      get :switch
      get :validation
    end

    namespace :components do
      get :accordion
      get :alert
      get :avatar
      get :badge
      get :breadcrumb
      get :button
      get :card
      get :combobox
      get :datalist
      get :dropdown
      get :flash
      get :modal
      get :navigation
      get :pagination
      get :tab
      get :toast
      get :tooltip
    end

    namespace :mailers do
      get :overview
      get :templates
      get :components
      # Pages from before the email system, kept so old links still land somewhere
      get :devise
      get :layout
      get :minimal
      get :promotion
      get :transactional
    end

    namespace :helpers do
      get :overview
      get :demo_avatar
      get :email_action
      get :email_callout
      get :icon
      get :nav_link
      get :spacer
      get :railsui_head
    end
  end

  scope controller: :default do
    get :index
    get :start
  end

  root to: 'admin#show'
end
