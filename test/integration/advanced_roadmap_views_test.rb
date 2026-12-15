# frozen_string_literal: true

require_relative '../test_helper'

class AdvancedRoadmapViewsTest < Redmine::IntegrationTest
  def setup
    super
    log_user('admin', 'admin')
  end

  def test_versions_show_page_renders
    get '/versions/2'
    assert_response :success
    assert_select 'h2', :text => /1\.0/
  end

  def test_roadmap_index_page_renders
    project = Project.find(1)
    get "/projects/#{project.identifier}/roadmap"
    assert_response :success
    assert_select '#roadmap'
  end

  def test_milestone_show_json
    milestone = Milestone.create!(
      :name => 'API Milestone',
      :project => Project.find(1),
      :user => User.find(1),
      :milestone_effective_date => Date.today + 14
    )

    get "/milestones/#{milestone.id}.json"
    assert_response :success

    payload = JSON.parse(response.body)
    assert_equal 'API Milestone', payload.dig('milestone', 'name')
    assert_equal milestone.milestone_effective_date.to_s,
                 payload.dig('milestone', 'milestone_effective_date')
  end

  def test_milestone_show_csv
    milestone = Milestone.create!(
      :name => 'CSV Milestone',
      :project => Project.find(1),
      :user => User.find(1),
      :milestone_effective_date => Date.today + 14
    )

    get "/milestones/#{milestone.id}.csv"
    assert_response :success
    assert_includes response.body, 'CSV Milestone'
  end

  def test_milestone_new_page_renders
    get '/projects/1/milestones/new'
    assert_response :success
    assert_select 'form'
  end

  def test_create_milestone_html
    version = Version.find(3)
    assert_difference 'Milestone.count' do
      post(
        '/projects/1/milestones',
        :params => {
          :milestone => { :name => 'HTML Milestone', :milestone_effective_date => '2030-02-01' },
          :versions => [version.id]
        }
      )
    end
    assert_response :redirect

    milestone = Milestone.order(:id).last
    assert_equal 'HTML Milestone', milestone.name
    assert_equal [version.id], milestone.versions.pluck(:id)
  end

  def test_update_milestone_html
    milestone = Milestone.create!(
      :name => 'Before Update',
      :project => Project.find(1),
      :user => User.find(1)
    )

    patch(
      "/milestones/#{milestone.id}",
      :params => { :milestone => { :name => 'After Update' }, :versions => [Version.find(3).id] }
    )
    assert_response :redirect
    assert_equal 'After Update', milestone.reload.name
    assert_equal [Version.find(3).id], milestone.versions.pluck(:id)
  end

  def test_destroy_milestone_html
    milestone = Milestone.create!(
      :name => 'Delete Me',
      :project => Project.find(1),
      :user => User.find(1)
    )

    assert_difference 'Milestone.count', -1 do
      delete "/milestones/#{milestone.id}"
    end
    assert_response :redirect
  end
end
