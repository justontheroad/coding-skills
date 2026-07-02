package cn.qhdata.stxz.infrastructure.content.application.service.impl;

import cn.hutool.core.lang.tree.Tree;
import cn.qhdata.stxz.common.api.permission.contracts.DefaultReturnEntity;
import cn.qhdata.stxz.common.api.permission.contracts.ICheckHorizontalByEntityUserId;
import cn.qhdata.stxz.common.domain.base.BaseEntity;
import cn.qhdata.stxz.common.web.components.page.TableDataInfo;
import cn.qhdata.stxz.infrastructure.content.application.service.ICollectionAndContentApplicationService;
import cn.qhdata.stxz.infrastructure.content.domain.collection.dto.*;
import cn.qhdata.stxz.infrastructure.content.domain.collection.entity.Collection;
import cn.qhdata.stxz.infrastructure.content.domain.collection.entity.CollectionLabel;
import cn.qhdata.stxz.infrastructure.content.domain.collection.entity.UsedCollectionFolder;
import cn.qhdata.stxz.infrastructure.content.domain.collection.service.CollectionLabelService;
import cn.qhdata.stxz.infrastructure.content.domain.collection.service.CollectionMainService;
import cn.qhdata.stxz.infrastructure.content.domain.collection.service.CollectionService;
import com.baomidou.dynamic.datasource.annotation.DSTransactional;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.annotation.Primary;
import org.springframework.stereotype.Service;

import java.util.*;

@Slf4j
@Primary
@Service
public class CollectionAndContentApplicationServiceImpl implements ICollectionAndContentApplicationService, ICheckHorizontalByEntityUserId {
    @Autowired
    private CollectionMainService collectionMainService;

    @Autowired
    private CollectionService collectionService;

    @Autowired
    private CollectionLabelService collectionLabelService;

    @DSTransactional
    @Override
    public Long addFolder(FolderOfCollectionDTO dto) {
        return collectionService.addFolder(dto);
    }

    @DSTransactional
    @Override
    public Integer delete(CommonRemoveForUserDTO dto) {
        return collectionMainService.delete(dto);
    }

    @DSTransactional
    @Override
    public Integer deleteFromPush(CommonRemoveForUserDTO dto) {
        return collectionMainService.deleteFromPush(dto);
    }

    @Override
    public List<Tree<Long>> getFolderTree(CollectionQuery query) {
        return collectionMainService.getFolderTree(query);
    }

    @DSTransactional
    @Override
    public Long saveCollectionLabel(CollectionLabelDTO dto) {
        return collectionLabelService.saveCollectionLabelForUser(dto);
    }

    @Override
    public List<CollectionLabel> getCollectionLabel(CollectionLabelQuery query) {
        return collectionLabelService.getListByUserId(query.getUserId(), null);
    }

    @Override
    public List<Tree<Long>> getCollectionTree(CollectionUserQuery query) {
        return collectionMainService.getCollectionTree(query);
    }

    @Override
    public TableDataInfo getCollectionChildren(CollectionUserQuery query) {
        return collectionMainService.getCollectionChildren(query);
    }

    @Override
    public Boolean hasChildren(CollectionUserQuery query) {
        return collectionMainService.hasChildren(query);
    }

    @Override
    public Map<String, Object> conditionForCollectionChildren(CollectionUserQuery query) {
        return collectionMainService.conditionForCollectionChildren(query);
    }

    @Override
    public List<CollectionDTO> searchCollections(CollectionUserQuery query) {
        return collectionMainService.searchCollections(query);
    }

    @Override
    public TableDataInfo searchCollectionsWithPaging(CollectionUserQuery query) {
        return collectionMainService.searchCollectionsWithPaging(query);
    }

    @DSTransactional
    @Override
    public Long addCollection(CollectionEditDTO dto) {
        return collectionMainService.addCollection(dto);
    }

    @Override
    public Long addCollectionFromPush(CollectionFromPushDTO dto) {
        return collectionMainService.addCollectionFromPush(dto);
    }

    @Override
    public Integer modifyCollectionName(CollectionNameEditDTO dto) {
        return collectionMainService.modifyCollectionName(dto);
    }

    @DSTransactional
    @Override
    public Integer moveCollection(CollectionMoveDTO dto) {
        return collectionMainService.moveCollection(dto);
    }

    @DSTransactional
    @Override
    public Integer moveFolder(CollectionMoveDTO dto) {
        return collectionMainService.moveFolder(dto);
    }

    @DSTransactional
    @Override
    public Integer moveFolder(CollectionMoveV2DTO dto) {
        return collectionMainService.moveFolder(dto);
    }

    @DSTransactional
    @Override
    public Integer collectionMoveToFolder(CollectionMoveDTO dto) {
        return collectionMainService.collectionMoveToFolder(dto);
    }

    @Override
    public Map<Long, Boolean> pushContentsHasBeenCollection(List<Long> pushContentIds, Long userId) {
        return collectionMainService.pushContentsHasBeenCollection(pushContentIds, userId);
    }

    @Override
    public Long getUsedFolder(Long userId) {
        UsedCollectionFolder info = collectionService.getUsageInfo(userId);
        return null != info ? info.getCollectionId() : CollectionService.ROOT_COLLECTION_ID;
    }

    @Override
    public void repairCollectionLabelIds() {
        collectionMainService.repairCollectionLabelIds();
    }

    @Override
    public BaseEntity selectEntity4Horizontal(Long id, Class<?> clazz) {
        if (clazz == Collection.class) {
            return selectEntity4Horizontal(id);
        }

        return new DefaultReturnEntity();
    }

    /**
     * 获取收藏/文件夹实体
     *
     * @param id 收藏/文件夹id
     * @return 收藏/文件夹实体
     */
    private Collection selectEntity4Horizontal(Long id) {
        if (id.equals(0L)) {
            // 0是每个人的父级目录
            Collection collection = new Collection();
            collection.setId(id);
            collection.setUserId(0L);
            return collection;
        }
        return collectionService.selectEntity4Horizontal(id);
    }
}
