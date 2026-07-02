package cn.qhdata.stxz.infrastructure.content.domain.collection.dto;

import cn.qhdata.stxz.common.user.dto.IUser;
import lombok.Data;

import javax.validation.constraints.NotNull;

@Data
public class CollectionLabelQuery implements IUser {
    // @NotBlank(message = "id必填")
    private String ids;

    // @NotNull(message = "用户id必填")
    private Long userId;
}
