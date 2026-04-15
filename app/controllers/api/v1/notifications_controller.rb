module Api
  module V1
    class NotificationsController < Api::BaseController
      def index
        notifications = Notification.where(user: current_user).recent

        notifications = notifications.unread if params[:unread] == "true"

        render_success(
          notifications: notifications.map { |n| NotificationSerializer.basic(n) },
          unread_count: NotificationService.unread_count(current_user)
        )
      end

      def mark_read
        notification = Notification.where(user: current_user).find(params[:id])
        NotificationService.mark_read(notification)

        render_success(message: "Notification marked as read")
      end

      def mark_all_read
        NotificationService.mark_all_read(current_user)

        render_success(message: "All notifications marked as read")
      end
    end
  end
end
