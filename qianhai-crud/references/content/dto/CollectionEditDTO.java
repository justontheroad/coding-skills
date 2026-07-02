package cn.qhdata.stxz.infrastructure.content.domain.collection.dto;

import cn.qhdata.stxz.common.user.dto.IUserSimpleInfo;
import cn.qhdata.stxz.infrastructure.content.domain.collection.entity.Collection;
import lombok.Data;
import lombok.EqualsAndHashCode;

import javax.validation.constraints.NotBlank;

@EqualsAndHashCode(callSuper = true)
@Data
public class CollectionEditDTO extends Collection implements IUserSimpleInfo {
    /**
     * 是否随动态数据更新
     */
    // @NotNull(message = "是否随动态数据更新必填")
    protected Integer isDynamicData;

    /**
     * 内容数据
     */
    @NotBlank(message = "内容数据必填")
    protected String contentData;
}
