package cn.qhdata.stxz.infrastructure.content.domain.collection.service;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.collection.ListUtil;
import cn.qhdata.stxz.infrastructure.content.domain.collection.entity.CollectionLabel;
import cn.qhdata.stxz.infrastructure.content.domain.collection.repository.CollectionLabelRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class CollectionLabelService {
    @Autowired
    private CollectionLabelRepository collectionLabelRepository;

    /**
     * 根据用户id获取列表
     *
     * @param userId 用户id
     * @param ids 标签id列表，可以为null，即查询该用户的标签
     * @return 标签列表
     */
    public List<CollectionLabel> getListByUserId(Long userId, List<Long> ids) {
        return collectionLabelRepository.selectListByUserId(userId, ids);
    }

    /**
     * 获取标签列表
     *
     * @param ids 标签id列表
     * @return 标签列表
     */
    public List<CollectionLabel> getListByIds(List<Long> ids) {
        if (CollUtil.isEmpty(ids)) {
            return ListUtil.empty();
        }
        return collectionLabelRepository.selectBatchIds(ids);
    }

    /**
     * 保存收藏标签
     *
     * @param entity 实体
     * @return 自增id
     */
    public Long saveCollectionLabelForUser(CollectionLabel entity) {
        // 检查该用户是否有同名的收藏标签
        CollectionLabel collectionLabel = collectionLabelRepository.selectByNameAndUserId(entity.getLabelName(), entity.getUserId());
        if (null != collectionLabel) {
            return collectionLabel.getId();
        }
        // 添加收藏标签
        if (0 < collectionLabelRepository.insert(entity)) {
            return entity.getId();
        }
        return 0L;
    }

}
