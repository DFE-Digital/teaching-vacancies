class Publishers::Organisations::CampusesController < Publishers::OrganisationsController
  before_action :redirect_unless_college

  def new
    @campus = organisation.campuses.build
  end

  def edit
    campus
  end

  def create
    @campus = organisation.campuses.build(campus_params)

    if @campus.save
      redirect_to campuses_path, success: t(".success", name: @campus.name)
    else
      render :new
    end
  end

  def update
    if campus.update(campus_params)
      redirect_to campuses_path, success: t(".success", name: campus.name)
    else
      render :edit
    end
  end

  def confirm_destroy
    campus
  end

  def destroy
    campus.discard
    redirect_to campuses_path, success: t(".success", name: campus.name)
  end

  private

  # params[:id] is the campus here, so the organisation comes from :organisation_id
  def organisation
    id = params[:organisation_id]
    @organisation ||= if id.in?([current_organisation.friendly_id, current_organisation.id])
                        current_organisation
                      elsif current_organisation.is_a?(SchoolGroup)
                        current_organisation.schools.friendly.find(id)
                      end
    raise ActiveRecord::RecordNotFound unless @organisation

    @organisation
  end

  def redirect_unless_college
    redirect_to publishers_organisation_path(organisation) unless organisation.fe_college?
  end

  def campus
    @campus ||= organisation.campuses.kept.find(params.expect(:id))
  end

  def campuses_path
    publishers_organisation_path(organisation, anchor: "campuses")
  end

  def campus_params
    params.expect(campus: %i[name address_line1 address_line2 town county postcode])
  end
end
