# frozen_string_literal: true

require_relative '../test_helper'

class AdvancedRoadmapApiTest < Redmine::ApiTest::Base
  def setup
    super
    @project = Project.find(1)
    @milestone = Milestone.create!(
      :name => 'API Milestone',
      :description => 'Milestone for API tests',
      :project => @project,
      :user => User.find(1),
      :milestone_effective_date => Date.today + 14
    )
  end

  def test_get_milestones_json
    get '/milestones.json', :headers => credentials('admin')
    assert_response :success
    assert_equal 'application/json', @response.media_type

    payload = JSON.parse(response.body)
    assert_operator payload['total_count'], :>=, 1
    assert_equal payload['milestones'].size, payload['total_count']
    milestone = payload['milestones'].detect { |m| m['id'] == @milestone.id }
    assert_not_nil milestone
    assert_equal 'API Milestone', milestone['name']
    assert_kind_of Hash, milestone['totals']
    assert_equal @project.id, milestone['project']['id']
  end

  def test_get_project_milestones_json
    get "/projects/#{@project.id}/milestones.json", :headers => credentials('admin')
    assert_response :success

    payload = JSON.parse(response.body)
    assert_equal [@milestone.id], payload['milestones'].map { |m| m['id'] }
  end

  def test_get_milestone_json
    get "/milestones/#{@milestone.id}.json", :headers => credentials('admin')
    assert_response :success

    payload = JSON.parse(response.body)['milestone']
    assert_equal @milestone.id, payload['id']
    assert_equal 'API Milestone', payload['name']
    assert_equal 'Milestone for API tests', payload['description']
    assert_equal @milestone.milestone_effective_date.to_s, payload['milestone_effective_date']
    assert_equal false, payload['completed']
    assert_equal false, payload['overdue']
    assert_kind_of Array, payload['versions']
    assert_kind_of Hash, payload['totals']
    assert_includes payload['totals'].keys, 'estimated_hours'
    assert_includes payload['totals'].keys, 'rest_hours'
    assert_includes payload['totals'].keys, 'issues_count'
  end

  def test_get_milestone_xml
    get "/milestones/#{@milestone.id}.xml", :headers => credentials('admin')
    assert_response :success
    assert_equal 'application/xml', @response.media_type
    assert_select 'milestone id', :text => @milestone.id.to_s
    assert_select 'milestone name', :text => 'API Milestone'
  end

  def test_create_milestone_json
    version = Version.find(3)
    assert_difference 'Milestone.count' do
      assert_difference 'MilestoneVersion.count', 1 do
        post(
          "/projects/#{@project.id}/milestones.json",
          :params => {
            :milestone => { :name => 'New API Milestone', :milestone_effective_date => '2030-01-15' },
            :version_ids => [version.id]
          },
          :headers => credentials('admin')
        )
      end
    end
    assert_response :created
    assert_equal 'application/json', @response.media_type

    created = Milestone.order(:id).last
    assert_equal 'New API Milestone', created.name
    assert_equal Date.parse('2030-01-15'), created.milestone_effective_date
    assert_equal [version.id], created.versions.pluck(:id)

    payload = JSON.parse(response.body)['milestone']
    assert_equal created.id, payload['id']
    assert_equal [version.id], payload['versions'].map { |v| v['id'] }
    assert_includes response.location, "/milestones/#{created.id}"
  end

  def test_create_milestone_json_validation_error
    assert_no_difference 'Milestone.count' do
      post(
        "/projects/#{@project.id}/milestones.json",
        :params => { :milestone => { :name => '' } },
        :headers => credentials('admin')
      )
    end
    assert_response :unprocessable_content

    payload = JSON.parse(response.body)
    assert_kind_of Array, payload['errors']
    assert payload['errors'].any?
  end

  def test_create_milestone_json_invalid_version_id
    assert_no_difference 'Milestone.count' do
      post(
        "/projects/#{@project.id}/milestones.json",
        :params => { :milestone => { :name => 'Bad version milestone' }, :version_ids => [999_999] },
        :headers => credentials('admin')
      )
    end
    assert_response :unprocessable_content
  end

  def test_update_milestone_json
    new_version = Version.find(3)

    patch(
      "/milestones/#{@milestone.id}.json",
      :params => {
        :milestone => { :name => 'Updated API Milestone' },
        :version_ids => [new_version.id]
      },
      :headers => credentials('admin')
    )
    assert_response :no_content

    @milestone.reload
    assert_equal 'Updated API Milestone', @milestone.name
    assert_equal [new_version.id], @milestone.versions.pluck(:id)
  end

  def test_update_milestone_json_validation_error
    patch(
      "/milestones/#{@milestone.id}.json",
      :params => { :milestone => { :name => '' } },
      :headers => credentials('admin')
    )
    assert_response :unprocessable_content
    assert_equal 'API Milestone', @milestone.reload.name
  end

  def test_delete_milestone_json
    assert_difference 'Milestone.count', -1 do
      delete "/milestones/#{@milestone.id}.json", :headers => credentials('admin')
    end
    assert_response :no_content
  end

  def test_create_milestone_requires_permission
    assert_no_difference 'Milestone.count' do
      post(
        "/projects/#{@project.id}/milestones.json",
        :params => { :milestone => { :name => 'Anonymous milestone' } }
      )
    end
    assert_response :unauthorized
  end

  def test_get_milestone_requires_authentication_when_login_required
    with_settings :login_required => '1' do
      get "/milestones/#{@milestone.id}.json"
      assert_response :unauthorized
    end
  end

  def test_get_private_project_milestone_is_denied
    private_project = Project.find(2)
    private_project.update_columns(:is_public => false)
    private_milestone = Milestone.create!(
      :name => 'Private Milestone',
      :project => private_project,
      :user => User.find(1)
    )

    get "/milestones/#{private_milestone.id}.json"
    assert_not_equal 200, response.status
  end
end
