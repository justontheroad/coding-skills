package cn.qhdata.stxz.infrastructure.message.resource;

import cn.hutool.core.bean.BeanUtil;
import cn.qhdata.stxz.common.web.annotation.EnablePaging;
import cn.qhdata.stxz.common.web.base.WebBaseResource;
import cn.qhdata.stxz.common.web.components.page.TableDataInfo;
import cn.qhdata.stxz.common.web.response.CommonResult;
import cn.qhdata.stxz.common.remote.infrastructure.message.dto.RemoteAnyMessageQuery;
import cn.qhdata.stxz.common.remote.infrastructure.message.dto.RemoteMessageDTO;
import cn.qhdata.stxz.common.user.infrastructure.annotation.SecurelyAttachUserInfo;
import cn.qhdata.stxz.common.user.infrastructure.components.UserSecurity;
import cn.qhdata.stxz.infrastructure.message.application.service.IMessageApplicationService;
import cn.qhdata.stxz.infrastructure.message.domain.message.dto.MessageDetailQuery;
import cn.qhdata.stxz.infrastructure.message.domain.message.dto.MessageRecordQuery;
import cn.qhdata.stxz.infrastructure.message.domain.message.dto.RemoteMessageUserDTO;
import cn.qhdata.stxz.infrastructure.message.domain.message.entity.Message;
import cn.qhdata.stxz.infrastructure.message.domain.message.entity.MessageTemplate;
import lombok.extern.slf4j.Slf4j;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@Slf4j
@RestController
@RequestMapping("/api/message")
public class MessageResource extends WebBaseResource {
    private final IMessageApplicationService messageApplicationService;

    MessageResource(IMessageApplicationService messageApplicationService) {
        this.messageApplicationService = messageApplicationService;
    }

//    @SecurelyAttachUserInfo
//    @EnablePaging
//    @GetMapping("/search-received-message")
//    public CommonResult<List<MessageRecordDTO>> searchReceivedMessage(@Validated MessageRecordQuery query) {
//        // safeAdditionUserId(query);
//        return success(messageApplicationService.searchReceivedMessage(query));
//    }

    @SecurelyAttachUserInfo
    @EnablePaging
    @GetMapping("/search-received-message")
    public CommonResult<TableDataInfo> searchReceivedMessageWithPaging(@Validated MessageRecordQuery query) {
        // safeAdditionUserId(query);
        return success(messageApplicationService.searchReceivedMessageWithPaging(query));
    }

    @SecurelyAttachUserInfo
    @GetMapping("/details")
    public CommonResult<Message> getMessage(@Validated MessageDetailQuery query) {
        // safeAdditionUserId(query);
        return success(messageApplicationService.getMessageAndRead(query));
    }

    @GetMapping("/any-message")
    public CommonResult<RemoteMessageDTO> anyMessage(@Validated RemoteAnyMessageQuery query) {
        UserSecurity.userMustLogin();
        return success(messageApplicationService.getAnyMessage(query));
    }

    @PostMapping("/send")
    public CommonResult<Long> sendMessage(@Validated @RequestBody RemoteMessageUserDTO remoteMessageUserDTO) {
        UserSecurity.userMustLogin();
        // safeAdditionUserSimpleInfo(remoteMessageUserDTO);
        RemoteMessageDTO dto = BeanUtil.toBean(remoteMessageUserDTO, RemoteMessageDTO.class);
        return success(messageApplicationService.sendMessage(dto));
    }

    @GetMapping("/templates/{discard}")
    public CommonResult<List<MessageTemplate>> getAllMessageTemplate(@PathVariable Boolean discard) {
        return success(messageApplicationService.getAllMessageTemplate(discard));
    }
}
