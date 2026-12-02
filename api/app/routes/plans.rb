# frozen_string_literal: true

# The plans endpoints.
class App
  options '/plans' do
    response['Access-Control-Allow-Origin'] = '*'
    response['Access-Control-Allow-Headers'] = 'Content-Type,Authorization'
    response['Access-Control-Allow-Methods'] = 'GET, POST'
  end

  options '/plans/:id' do
    response['Access-Control-Allow-Origin'] = '*'
    response['Access-Control-Allow-Headers'] = 'Content-Type,Authorization'
    response['Access-Control-Allow-Methods'] = 'GET, PUT, DELETE'
  end

  get '/plans' do
    now = Time.now
    from = time_param(:from, now - (30 * 24 * 60 * 60))
    to = time_param(:to, now + (1 * 24 * 60 * 60))

    all_plans = plans.to_a
    all_plans.select! { |p| p[:created_at] > from && p[:created_at] < to }

    status 200
    { data: all_plans }.to_json
  end

  post '/plans' do
    plan_hash = plan_params.to_h.transform_keys(&:to_sym)

    # A plan always starts with a revision, so validate both before writing
    # anything. plan_id and number are assigned below; placeholders satisfy
    # the contract.
    errors = PlanContract.new.call(plan_hash).errors(full: true).to_h
    unprocessable_entity!(errors) unless errors.empty?

    errors = RevisionContract.new.call(plan_hash.merge(plan_id: 0, number: 0))
                             .errors(full: true).to_h
    unprocessable_entity!(errors) unless errors.empty?

    new_plan = plan_repo.transaction do
      created = plan_repo.create(plan_hash)
      revision_repo.create_next(created[:id], plan_hash)
      created
    end
    updated_plan = plan_repo.plan_with_revisions(new_plan.locator).one!

    response.headers['Location'] =
      "#{request.scheme}://#{request.host}/plans/#{new_plan.locator}"
    status 201
    { data: updated_plan.to_h }.to_json
  end

  get '/plans/:id' do
    if plan
      status 200
      { data: plan.to_h }.to_json
    else
      resource_not_found
    end
  end

  put '/plans/:id' do
    if plan.nil?
      resource_not_found
    else
      plan_hash = plan.to_h
      plan_params.each do |k, v|
        plan_hash[k.to_sym] = v
      end

      errors = PlanContract.new.call(plan_hash).errors(full: true).to_h

      if errors.empty?
        updated_plan = plan_repo.update(plan.id, plan_params)

        status :ok
        { data: updated_plan.to_h }.to_json
      else
        unprocessable_entity!(errors)
      end
    end
  end

  delete '/plans/:id' do
    if plan.nil?
      resource_not_found
    else
      plan_repo.delete(plan.id)
      status :no_content
    end
  end

  private

  def plan
    @plan ||= plan_repo.plan_with_revisions(params[:id]).one!
  end

  def plans
    @plans ||= MAIN_CONTAINER.relations[:plans].active
  end

  def plan_params
    params[:data]&.slice(:name, :location) || {}
  end

  def plan_repo
    @plan_repo ||= PlanRepo.new(MAIN_CONTAINER)
  end
end
