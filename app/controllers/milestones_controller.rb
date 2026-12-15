# encoding: UTF-8

require 'csv'

class MilestonesController < ApplicationController
  accept_api_auth :index, :show, :create, :update, :destroy

  menu_item :roadmap
  self.model_object = Milestone

  before_action :find_model_object,
                :only => [:show, :edit, :update, :destroy]
  before_action :find_project_from_association,
                :only => [:show, :edit, :update, :destroy]
  before_action :find_project_by_project_id,
                :only => [:new, :create]
  before_action :find_optional_project_for_index,
                :only => [:index]
  before_action :authorize_view,
                :only => [:index, :show]
  before_action :authorize,
                :only => [:new, :create, :edit, :update, :destroy]

  helper :custom_fields
  helper :projects
  helper :versions
  include CustomFieldsHelper
  include ProjectsHelper
  include VersionsHelper

  def index
    scope = @project ? Milestone.visible.where(:project_id => @project.id) : Milestone.visible
    @total_count = scope.count
    @offset, @limit = api_offset_and_limit
    @milestones = (scope.to_a.sort[@offset, @limit] || [])

    respond_to do |format|
      format.html do
        if @project
          redirect_to project_path(@project, :tab => 'settings')
        else
          render_404
        end
      end
      format.api { render_milestones_api }
    end
  end

  def show
    @totals = Version.calculate_totals(@milestone.versions)
    @more_than_one_project = @milestone.versions.map(&:project_id).uniq.length > 1

    respond_to do |format|
      format.html do
        Version.sort_versions(@milestone.versions)
      end
      format.api { render_milestone_api(@milestone) }
      format.csv do
        csv_data = generate_milestone_csv(@milestone, @totals)
        send_data csv_data, :type => 'text/csv; header=present', :filename => "milestone-#{@milestone.id}-#{Date.today}.csv"
      end
    end
  end

  def new
    @projects = Project.active.sort { |a, b| a.name.downcase <=> b.name.downcase }
    @versions = @project.versions
    @milestone = Milestone.new
  rescue ActiveRecord::RecordNotFound
    render_404
  end

  def create
    @milestone = Milestone.new(:user_id => User.current.id, :project_id => @project.id)
    @milestone.safe_attributes = params[:milestone] if params[:milestone].present?

    version_ids = version_ids_param
    invalid_ids = invalid_version_ids(version_ids)

    if request.post? && invalid_ids.empty? && @milestone.save
      sync_versions(version_ids) unless version_ids.nil?
      respond_to do |format|
        format.html do
          flash[:notice] = l(:notice_successful_create)
          redirect_to :controller => :projects, :action => :settings, :tab => 'milestones', :id => @project
        end
        format.api do
          render_milestone_api(@milestone, :status => :created, :location => milestone_url(@milestone))
        end
      end
    else
      invalid_ids.each do |id|
        @milestone.errors.add(:base, l(:error_invalid_version_ids, :ids => id))
      end
      respond_to do |format|
        format.html do
          @projects = Project.active.sort { |a, b| a.name.downcase <=> b.name.downcase }
          @versions = @project.versions
          render :action => 'new'
        end
        format.api { render_validation_errors(@milestone) }
      end
    end
  rescue ActiveRecord::RecordNotFound
    render_404
  end

  def edit
    @projects = Project.active.sort { |a, b| a.name.downcase <=> b.name.downcase }
    @versions = @project.versions
  end

  def update
    @milestone.safe_attributes = params[:milestone] if params[:milestone].present?

    version_ids = version_ids_param
    invalid_ids = invalid_version_ids(version_ids)

    if invalid_ids.empty? && @milestone.save
      sync_versions(version_ids) unless version_ids.nil?
      respond_to do |format|
        format.html do
          flash[:notice] = l(:notice_successful_update)
          redirect_to :controller => :projects, :action => :settings, :tab => 'milestones', :id => @project
        end
        format.api { render_api_ok }
      end
    else
      invalid_ids.each do |id|
        @milestone.errors.add(:base, l(:error_invalid_version_ids, :ids => id))
      end
      respond_to do |format|
        format.html do
          @projects = Project.active.sort { |a, b| a.name.downcase <=> b.name.downcase }
          @versions = @project.versions
          render :action => 'edit'
        end
        format.api { render_validation_errors(@milestone) }
      end
    end
  end

  def destroy
    @milestone.destroy
    respond_to do |format|
      format.html do
        redirect_to :controller => :projects, :action => :settings, :tab => 'milestones', :id => @project
      end
      format.api { render_api_ok }
    end
  rescue StandardError
    message = l(:notice_unable_delete_milestone, :milestone_label => milestone_label)
    respond_to do |format|
      format.html do
        flash[:error] = message
        redirect_to :controller => :projects, :action => :settings, :tab => 'milestones', :id => @project
      end
      format.api { render_api_errors(message) }
    end
  end

  def total_graph
    head :no_content
  end

  private

  def find_optional_project_for_index
    return if params[:project_id].blank?
    @project = Project.find_by(:id => params[:project_id])
    render_404 unless @project
  end

  def authorize_view
    return true if @project.nil?
    return true if User.current.allowed_to?(:view_issues, @project)

    deny_access
    false
  end

  def version_ids_param
    list = params[:version_ids]
    list = params[:versions] if list.blank? && params[:versions].present?
    if list.blank? && params[:milestone].respond_to?(:[])
      list = params[:milestone][:version_ids]
    end
    return nil if list.nil?

    values = list.is_a?(Array) ? list : list.to_s.split(',')
    values.map { |value| value.to_i }.reject { |value| value <= 0 }.uniq
  end

  def invalid_version_ids(ids)
    return [] if ids.nil?

    allowed_ids = Version.visible(User.current).where(:id => ids).pluck(:id)
    ids - allowed_ids
  end

  def sync_versions(ids)
    ids = Array(ids).map(&:to_i).uniq
    existing_ids = @milestone.versions.pluck(:id)

    (existing_ids - ids).each do |version_id|
      MilestoneVersion.where(:milestone_id => @milestone.id, :version_id => version_id).destroy_all
    end
    (ids - existing_ids).each do |version_id|
      MilestoneVersion.create(:milestone_id => @milestone.id, :version_id => version_id)
    end
  end

  def can_view_estimated_hours?(project)
    User.current.allowed_to?(:view_issue_estimated_hours, project)
  end

  def can_view_time_entries?(project)
    User.current.allowed_to?(:view_time_entries, project)
  end

  def render_milestones_api
    payload = {
      :milestones => @milestones.map { |milestone| milestone_api_json(milestone) },
      :total_count => @total_count,
      :offset => @offset,
      :limit => @limit
    }
    if request.format.xml?
      render :xml => payload.to_xml(:root => 'milestones_response')
    else
      render :json => payload
    end
  end

  def render_milestone_api(milestone, options = {})
    data = milestone_api_json(milestone, :include_versions => true)
    status = options[:status] || :ok
    location = options[:location]
    if request.format.xml?
      render :xml => data.to_xml(:root => 'milestone'), :status => status, :location => location
    else
      render :json => { :milestone => data }, :status => status, :location => location
    end
  end

  def milestone_api_json(milestone, options = {})
    project = milestone.project
    versions = milestone.versions.select { |version| version.visible? }
    totals = Version.calculate_totals(versions)
    data = {
      :id => milestone.id,
      :project => { :id => project.id, :name => project.name },
      :name => milestone.name,
      :description => milestone.description,
      :milestone_effective_date => milestone.milestone_effective_date,
      :completed => milestone.completed?,
      :overdue => milestone.overdue?,
      :at_risk => milestone.at_risk?(totals),
      :versions_count => versions.size,
      :totals => totals_api_json(totals, project),
      :created_on => milestone.created_on,
      :updated_on => milestone.updated_on
    }
    if options[:include_versions]
      data[:versions] = versions.sort.map { |version| version_api_json(version) }
    end
    data
  end

  def totals_api_json(totals, project)
    data = {
      :completed_pourcent => totals[:completed_pourcent],
      :closed_pourcent => totals[:closed_pourcent],
      :issues_count => totals[:issues_count],
      :open_issues_count => totals[:open_issues_count],
      :closed_issues_count => totals[:closed_issues_count]
    }
    if can_view_estimated_hours?(project)
      data[:estimated_hours] = totals[:estimated_hours]
    end
    if can_view_time_entries?(project) && can_view_estimated_hours?(project)
      data[:spent_hours] = totals[:spent_hours]
      data[:rest_hours] = totals[:rest_hours]
      data[:speed_rest_hours] = totals[:speed_rest_hours]
      data[:parallel_rest_hours] = totals[:parallel_rest_hours]
      data[:parallel_speed_rest_hours] = totals[:parallel_speed_rest_hours]
      data[:total] = totals[:total]
    end
    data
  end

  def version_api_json(version)
    project = version.project
    data = {
      :id => version.id,
      :project => { :id => project.id, :name => project.name },
      :name => version.name,
      :status => version.status,
      :effective_date => version.effective_date,
      :completed_percent => version.completed_percent,
      :closed_percent => version.closed_percent,
      :issues_count => version.issues_count,
      :completed => version.completed?,
      :overdue => version.overdue?
    }
    if can_view_estimated_hours?(project)
      data[:estimated_hours] = version.estimated_hours
      data[:estimated_speed] = version.estimated_speed
    end
    if can_view_time_entries?(project) && can_view_estimated_hours?(project)
      data[:spent_hours] = version.spent_hours
      data[:rest_hours] = version.rest_hours
      data[:speed_rest_hours] = version.speed_rest_hours
      data[:parallel_rest_hours] = version.parallel_rest_hours
      data[:parallel_speed_rest_hours] = version.parallel_speed_rest_hours
    end
    data
  end

  def generate_milestone_csv(milestone, totals)
    CSV.generate(headers: true) do |csv|
      csv << ['Milestone', milestone.name]
      csv << ['Project', milestone.project.name]
      csv << ['Due Date', milestone.milestone_effective_date]
      csv << ['Status', milestone.completed? ? 'Closed' : (milestone.overdue? ? 'Overdue' : 'Open')]
      csv << ['Completion %', "#{totals[:completed_pourcent]}%"]
      csv << ['Total Estimated Hours', totals[:estimated_hours]]
      csv << ['Total Spent Hours', totals[:spent_hours]]
      csv << ['Total Remaining Hours', totals[:rest_hours]]
      csv << ['Parallel Remaining Hours', totals[:parallel_rest_hours]]
      csv << []
      csv << ['Version', 'Status', 'Effective Date', 'Completion %', 'Estimated Hours', 'Spent Hours', 'Remaining Hours']
      milestone.versions.each do |v|
        csv << [
          v.name,
          v.status,
          v.effective_date,
          "#{v.completed_percent}%",
          v.estimated_hours,
          v.spent_hours,
          v.rest_hours
        ]
      end
    end
  end

end
