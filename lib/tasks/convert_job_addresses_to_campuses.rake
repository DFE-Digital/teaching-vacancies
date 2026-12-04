desc "Convert legacy FE job addresses into saved campuses"
task convert_job_addresses_to_campuses: :environment do
  Vacancy.where.not(job_address_line1: [nil, ""]).find_each do |vacancy|
    Vacancies::ConvertJobAddressToCampus.new(vacancy).call
  end
end
