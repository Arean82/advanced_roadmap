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
end
