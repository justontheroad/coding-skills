package cn.qhdata.stxz.infrastructure.content.application.service;

import cn.hutool.core.lang.tree.Tree;
import cn.qhdata.stxz.common.web.components.page.TableDataInfo;
import cn.qhdata.stxz.infrastructure.content.domain.collection.dto.*;
import cn.qhdata.stxz.infrastructure.content.domain.collection.entity.CollectionLabel;

import java.util.List;
import java.util.Map;

public interface ICollectionAndContentApplicationService {
    /**
     * 添加文件夹
     *
     * @param dto 收藏文件夹dto
     * @return 自增id
     */
    Long addFolder(FolderOfCollectionDTO dto);

    /**
     * 删除文件夹/收藏
     *
     * @param dto 公共删除dto
     * @return 受影响的行数
     */
    Integer delete(CommonRemoveForUserDTO dto);

    /**
     * 使用推送id删除收藏
     *
     * @param dto 公共删除dto
     * @return 受影响的行数
     */
    Integer deleteFromPush(CommonRemoveForUserDTO dto);

    /**
     * 获取文件夹树
     *
     * @param query 收藏查询
     * @return 文件夹列表
     */
    List<Tree<Long>> getFolderTree(CollectionQuery query);

    /**
     * 保存收藏标签
     *
     * @param dto 收藏标签dto
     * @return 自增id
     */
    Long saveCollectionLabel(CollectionLabelDTO dto);

    /**
     * 获取收藏标签列表
     *
     * @param query 标签查询
     * @return 标签列表
     */
    List<CollectionLabel> getCollectionLabel(CollectionLabelQuery query);

    /**
     * 获取收藏树
     *
     * @param query 查询
     * @return 收藏夹
     */
    List<Tree<Long>> getCollectionTree(CollectionUserQuery query);

    /**
     * 获取收藏子集
     *
     * @param query 查询
     * @return 收藏分页表
     */
    TableDataInfo getCollectionChildren(CollectionUserQuery query);

    /**
     * 是否有子集
     *
     * @param query 查询
     * @return 是否有子集
     */
    Boolean hasChildren(CollectionUserQuery query);

    /**
     * 收藏子集的查询条件
     *
     * @param query 查询
     * @return 条件
     */
    Map<String, Object> conditionForCollectionChildren(CollectionUserQuery query);

    /**
     * 搜索收藏
     *
     * @param query 查询
     * @return 收藏DTO列表
     */
    @Deprecated
    List<CollectionDTO> searchCollections(CollectionUserQuery query);

    /**
     * 搜索收藏
     *
     * @param query 查询
     * @return 收藏DTO列表
     */
    TableDataInfo searchCollectionsWithPaging(CollectionUserQuery query);

    /**
     * 添加收藏
     *
     * @param dto 收藏dto
     * @return 自增id
     */
    Long addCollection(CollectionEditDTO dto);

    /**
     * 推送添加到收藏
     *
     * @param dto 推送添加到收藏dto
     * @return 自增id
     */
    Long addCollectionFromPush(CollectionFromPushDTO dto);

    /**
     * 修改收藏名称
     *
     * @param dto 收藏名称修改dto
     * @return 受影响的行数
     */
    Integer modifyCollectionName(CollectionNameEditDTO dto);

    /**
     * 移动文件夹/收藏
     *
     * @param dto 收藏移动dto
     * @return 受影响的行数
     */
    Integer moveCollection(CollectionMoveDTO dto);

    /**
     * 移动文件夹
     *
     * @param dto 收藏移动dto
     * @return 受影响的行数
     */
    Integer moveFolder(CollectionMoveDTO dto);

    /**
     * 移动文件夹-第二版
     *
     * @param dto 收藏移动dto
     * @return 受影响的行数
     */
    Integer moveFolder(CollectionMoveV2DTO dto);

    /**
     * 移动到文件夹
     *
     * @param dto 收藏移动dto
     * @return 受影响的行数
     */
    Integer collectionMoveToFolder(CollectionMoveDTO dto);

    /**
     * 推送内容已经被收藏
     *
     * @param pushContentIds 推送内容id列表
     * @param userId         用户id
     * @return 推送内容id与被收藏状态
     */
    Map<Long, Boolean> pushContentsHasBeenCollection(List<Long> pushContentIds, Long userId);

     /**
     * 收藏文件夹使用信息
     *
     * @param userId 用户id
     * @return 收藏文件夹的id
     */
     Long getUsedFolder(Long userId);

    /**
     * 修复收藏标签id
     */
    void repairCollectionLabelIds();
}
