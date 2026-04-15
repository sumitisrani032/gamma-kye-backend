class NotificationSerializer
  def self.basic(notification)
    {
      id: notification.id,
      title: notification.title,
      body: notification.body,
      notification_type: notification.notification_type,
      reference_type: notification.reference_type,
      reference_id: notification.reference_id,
      is_read: notification.is_read,
      read_at: notification.read_at,
      created_at: notification.created_at
    }
  end
end
