package pulseops.mobile.be.dto.service;

import lombok.Data;

/**
 * Request body for updating issue tracking on a service.
 * PUT /api/services/{id}/issue
 */
@Data
public class IssueUpdateRequest {
    /**
     * New issue status:
     *   OPEN        – sự cố mới phát hiện, chưa có người nhận
     *   IN_PROGRESS – đã có người đang xử lý
     *   RESOLVED    – đã giải quyết
     *   NONE        – đóng ticket, không có sự cố
     */
    private String issueStatus;

    /** Username của người nhận xử lý sự cố. */
    private String handledBy;

    /** Ghi chú thêm về nguyên nhân / hướng xử lý. */
    private String note;
}
