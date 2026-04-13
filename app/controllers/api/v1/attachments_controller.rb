module Api
  module V1
    class AttachmentsController < Api::BaseController
      def create
        attachment = Attachment.create!(
          uploaded_by: current_user,
          **attachment_params
        )

        render_created(
          message: "File recorded",
          attachment: AttachmentSerializer.basic(attachment)
        )
      end

      def show
        attachment = Attachment.find(params[:id])

        render_success(attachment: AttachmentSerializer.basic(attachment))
      end

      def destroy
        attachment = Attachment.find(params[:id])
        authorize_attachment_delete!(attachment)
        attachment.destroy!

        render_success(message: "File deleted")
      end

      private

      def attachment_params
        params.require(:attachment).permit(:file_name, :file_type, :file_size, :s3_key, :entity_type, :entity_id)
      end

      def authorize_attachment_delete!(attachment)
        return if can?("file", "delete", scope: "global")
        return if attachment.uploaded_by_id == current_user.id && can?("file", "delete", scope: "self")

        raise AuthorizationService::AccessDenied.new(resource: "file", action: "delete")
      end
    end
  end
end
