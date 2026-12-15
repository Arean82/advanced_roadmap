# frozen_string_literal: true

require_relative '../test_helper'

class AdvancedRoadmapVersionPatchTest < ActiveSupport::TestCase
  def setup
    User.current = User.find(1)
  end

  def teardown
    User.current = nil
  end

  def test_version_patch_is_applied
    assert_includes Version.included_modules, AdvancedRoadmap::VersionPatch
    assert_respond_to Version.new, :estimated_speed
    assert_respond_to Version.new, :rest_hours
    assert_respond_to Version.new, :speed_rest_hours
    assert_respond_to Version.new, :parallel_rest_hours
    assert_respond_to Version.new, :parallel_speed_rest_hours
  end

  def test_version_calculation_methods_return_values
    version = Version.find(3)

    assert_kind_of Numeric, version.rest_hours
    assert_kind_of Numeric, version.speed_rest_hours
    assert_kind_of Numeric, version.parallel_rest_hours
    assert_kind_of Numeric, version.parallel_speed_rest_hours
    assert version.estimated_speed.nil? || version.estimated_speed.is_a?(Numeric)
  end

  def test_parallel_factor_defaults_to_one_without_custom_field
    original = Setting.plugin_advanced_roadmap
    Setting.plugin_advanced_roadmap = original.merge('parallel_effort_custom_field' => '')
    assert_equal 1.0, Version.find(3).parallel_factor
  ensure
    Setting.plugin_advanced_roadmap = original
  end

  def test_calculate_totals_aggregates_versions
    versions = [Version.find(3)]
    totals = Version.calculate_totals(versions)

    assert_equal versions.sum(&:issues_count), totals[:issues_count]
    assert_equal versions.sum(&:rest_hours), totals[:rest_hours]
    assert_equal versions.sum(&:spent_hours), totals[:spent_hours]
  end
end

class MilestoneTest < ActiveSupport::TestCase
  def setup
    @project = Project.find(1)
    @user = User.find(1)
    @milestone = Milestone.create!(
      :name => 'Release Milestone',
      :description => 'Test milestone',
      :project => @project,
      :user => @user,
      :milestone_effective_date => Date.today + 7
    )
  end

  def test_requires_name
    milestone = Milestone.new(:project => @project, :user => @user)
    assert_not milestone.valid?
    assert milestone.errors[:name].present?
  end

  def test_name_must_be_unique_per_project
    duplicate = Milestone.new(:name => @milestone.name, :project => @project, :user => @user)
    assert_not duplicate.valid?
    assert duplicate.errors[:name].present?
  end

  def test_status_badge_for_open_milestone
    assert_includes @milestone.status_badge, 'badge-status-open'
    assert_not @milestone.completed?
    assert_not @milestone.overdue?
  end

  def test_milestone_with_closed_version_is_completed
    version = Version.create!(:project => @project, :name => 'Closed test version', :status => 'closed')
    @milestone.versions << version

    assert @milestone.completed?
    assert_includes @milestone.status_badge, 'badge-status-closed'
  end
end
