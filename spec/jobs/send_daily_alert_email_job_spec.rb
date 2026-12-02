require "rails_helper"

RSpec.describe SendDailyAlertEmailJob do
  subject(:job) { described_class.perform_later }

  describe "#perform" do
    let(:mail) { double(:mail) }

    context "with vacancies" do
      context "with multiple vacancies" do
        before do
          create(:vacancy, :published_slugged, publish_on: Date.current - 7)
          create(:vacancy, :published_slugged, publish_on: Date.yesterday - 1)
          create(:vacancy, :published_slugged, publish_on: Date.current)
        end

        let!(:yesterday) { create(:vacancy, :published_slugged, publish_on: Date.yesterday) }

        let!(:subscription) { create(:daily_subscription) }

        it "only includes yesterdays jobs" do
          expect(Jobseekers::AlertMailer).to receive(:alert).with(subscription.id, [yesterday].map(&:id)) { mail }
          expect(mail).to receive(:deliver_later) { ActionMailer::MailDeliveryJob.new }
          perform_enqueued_jobs { job }
        end
      end

      context "with single vacancy" do
        before do
          create(:vacancy, :published_slugged, publish_on: Date.yesterday)
        end

        let!(:subscription) { create(:daily_subscription) }

        it "sends an email" do
          expect(Jobseekers::AlertMailer).to receive(:alert).with(subscription.id, Vacancy.pluck(:id)) { mail }
          expect(mail).to receive(:deliver_later) { ActionMailer::MailDeliveryJob.new }
          perform_enqueued_jobs { job }
        end

        it "logs the job run statistics to Sentry" do
          contexts = instance_double(Hash)
          allow(contexts).to receive(:fetch).with(:active_job, {}).and_return({})
          scope_mock = instance_double(Sentry::Scope, set_transaction_name: nil,
                                                      transaction_name: nil,
                                                      transaction_source: nil,
                                                      contexts: contexts,
                                                      set_contexts: nil,
                                                      set_tags: nil)

          allow(Time).to receive(:current).and_return(Time.current, Time.current + 65)
          allow(Sentry).to receive(:capture_message)
          allow(Sentry).to receive(:with_scope).and_yield(scope_mock)

          expect(scope_mock).to receive(:set_context).with("Alert run Statistics", { duration: "1m 5s",
                                                                                     new_vacancies_count: 1,
                                                                                     subscriptions_count: 1,
                                                                                     sent_alerts_count: 1,
                                                                                     vacancies_in_alerts_count: 1 })
          expect(Sentry).to receive(:capture_message).with(
            "SendDailyAlertEmailJob run successfully (duration: 1m 5s)",
            level: :info,
            fingerprint: ["{{ transaction }}"],
          )
          perform_enqueued_jobs { job }
        end

        context "when subscription does not have an email address" do
          before do
            subscription.update!(email: nil)
          end

          it "does not send an email" do
            expect(Jobseekers::AlertMailer).to_not receive(:alert).with(subscription.id, Vacancy.pluck(:id)) { mail }
            perform_enqueued_jobs { job }
          end
        end

        context "when a run exists" do
          before do
            create(:alert_run, subscription: subscription, run_on: Date.current)
          end

          it "does not send another email" do
            expect(Jobseekers::AlertMailer).to_not receive(:alert)
            perform_enqueued_jobs { job }
          end
        end

        context "when email notifications are disabled", :disable_email_notifications do
          it "does not send an email or create a run" do
            expect(Jobseekers::AlertMailer).to_not receive(:alert)
            perform_enqueued_jobs { job }
            expect(subscription.alert_runs.count).to eq(0)
          end
        end
      end
    end

    context "with no vacancies" do
      let!(:subscription) { create(:subscription, frequency: :daily) }

      it "does not send an email or create a run" do
        expect(Jobseekers::AlertMailer).to_not receive(:alert)
        perform_enqueued_jobs { job }
        expect(subscription.alert_runs.count).to eq(0)
      end
    end
  end

  describe "#subscriptions" do
    let(:job) { described_class.new }

    it "gets active daily subscriptions" do
      expect(Subscription).to receive_message_chain(:kept, :daily).and_return(
        Subscription.kept.where(frequency: :daily),
      )
      job.subscriptions
    end
  end
end
